require 'rails_helper'

RSpec.describe Reservation, type: :model do
  describe 'Associations' do
    it { is_expected.to belong_to(:room) }
    it { is_expected.to belong_to(:user) }
  end

  describe 'Enums' do
    it { is_expected.to define_enum_for(:recurring) \
      .with_values(daily: 'daily', weekly: 'weekly') \
      .backed_by_column_of_type(:string) }
  end

  describe 'Validations' do
    describe 'presence validations' do
      it { is_expected.to validate_presence_of(:room) }
      it { is_expected.to validate_presence_of(:user) }
      it { is_expected.to validate_presence_of(:starts_at) }
      it { is_expected.to validate_presence_of(:ends_at) }
    end

    describe 'length validations' do
      it { is_expected.to validate_length_of(:title).is_at_most(100) }
    end

    describe 'ends_after_starts validation' do
      let(:reservation) { build(:reservation) }

      it 'is valid when ends_at is after starts_at' do
        expect(reservation).to be_valid
      end

      it 'is invalid when ends_at equals starts_at' do
        reservation.ends_at = reservation.starts_at
        expect(reservation).not_to be_valid
        expect(reservation.errors[:ends_at]).to be_present
      end

      it 'is invalid when ends_at is before starts_at' do
        reservation.ends_at = reservation.starts_at - 1.hour
        expect(reservation).not_to be_valid
      end
    end

    describe 'maximum_duration validation' do
      let(:reservation) { build(:reservation) }

      it 'is valid for 4 hours duration' do
        reservation.ends_at = reservation.starts_at + 4.hours
        expect(reservation).to be_valid
      end

      it 'is invalid for more than 4 hours' do
        reservation.ends_at = reservation.starts_at + 5.hours
        expect(reservation).not_to be_valid
        expect(reservation.errors[:ends_at]).to include(
          "Reservation cannot be longer than 4 hours"
        )
      end

      it 'is valid for 3 hours duration' do
        reservation = build(:reservation, :long)
        expect(reservation).to be_valid
      end

      it 'is invalid for 5 hours duration' do
        reservation = build(:reservation, :too_long)
        expect(reservation).not_to be_valid
      end
    end

    describe 'within_business_hours validation' do
      let(:user) { create(:user) }
      let(:room) { create(:room) }

      it 'is valid for Monday 10:00-11:00' do
        next_monday = Time.zone.now.next_occurring(:monday)
        reservation = build(:reservation, user: user, room: room, \
          starts_at: next_monday.change(hour: 10, min: 0),
          ends_at: next_monday.change(hour: 11, min: 0))
        expect(reservation).to be_valid
      end

      it 'is invalid for different days' do
        monday = Time.zone.now.next_occurring(:monday)
        reservation = build(:reservation, user: user, room: room, \
          starts_at: monday.change(hour: 10, min: 0),
          ends_at: monday.tomorrow.change(hour: 11, min: 0))
        expect(reservation).not_to be_valid
      end

      it 'is invalid for Saturday' do
        next_saturday = Time.zone.now.next_occurring(:saturday)
        reservation = build(:reservation, user: user, room: room, \
          starts_at: next_saturday.change(hour: 10, min: 0),
          ends_at: next_saturday.change(hour: 11, min: 0))
        expect(reservation).not_to be_valid
      end

      it 'is invalid before 9:00 AM' do
        next_monday = Time.zone.now.next_occurring(:monday)
        reservation = build(:reservation, user: user, room: room, \
          starts_at: next_monday.change(hour: 8, min: 30),
          ends_at: next_monday.change(hour: 9, min: 30))
        expect(reservation).not_to be_valid
      end

      it 'is invalid after 6:00 PM' do
        next_monday = Time.zone.now.next_occurring(:monday)
        reservation = build(:reservation, user: user, room: room, \
          starts_at: next_monday.change(hour: 17, min: 0),
          ends_at: next_monday.change(hour: 19, min: 0))
        expect(reservation).not_to be_valid
      end
    end

    describe 'no_overlapping_active_reservations validation' do
      let(:user) { create(:user) }
      let(:room) { create(:room) }

      it 'is valid when no overlapping reservations' do
        monday = Time.zone.now.next_occurring(:monday)
        create(:reservation, user: user, room: room, \
          starts_at: monday.change(hour: 10, min: 0),
          ends_at: monday.change(hour: 11, min: 0))

        reservation = build(:reservation, user: user, room: room, \
          starts_at: monday.change(hour: 12, min: 0),
          ends_at: monday.change(hour: 13, min: 0))

        expect(reservation).to be_valid
      end

      it 'is invalid when overlaps with active' do
        monday = Time.zone.now.next_occurring(:monday)
        existing = create(:reservation, user: user, room: room, \
          starts_at: monday.change(hour: 10, min: 0),
          ends_at: monday.change(hour: 11, min: 0))

        reservation = build(:reservation, user: user, room: room, \
          starts_at: monday.change(hour: 10, min: 30),
          ends_at: monday.change(hour: 11, min: 30))

        expect(reservation).not_to be_valid
      end

      it 'is valid when overlaps with cancelled' do
        monday = Time.zone.now.next_occurring(:monday)
        create(:reservation, :cancelled, user: user, room: room, \
          starts_at: monday.change(hour: 10, min: 0),
          ends_at: monday.change(hour: 11, min: 0))

        reservation = build(:reservation, user: user, room: room, \
          starts_at: monday.change(hour: 10, min: 0),
          ends_at: monday.change(hour: 11, min: 0))

        expect(reservation).to be_valid
      end
    end

    describe 'active_reservation_limit validation' do
      let(:user) { create(:user) }
      let(:room) { create(:room) }

      it 'is valid when user has less than 3 active reservations' do
        monday = Time.zone.now.next_occurring(:monday)
        2.times do |i|
          create(:reservation, user: user, room: room, \
            starts_at: monday.change(hour: 10 + i, min: 0),
            ends_at: monday.change(hour: 11 + i, min: 0))
        end

        reservation = build(:reservation, user: user, room: room, \
          starts_at: monday.change(hour: 12, min: 0),
          ends_at: monday.change(hour: 13, min: 0))

        expect(reservation).to be_valid
      end

      it 'is invalid when user has 3 active reservations' do
        monday = Time.zone.now.next_occurring(:monday)
        3.times do |i|
          create(:reservation, user: user, room: room, \
            starts_at: monday.change(hour: 10 + i, min: 0),
            ends_at: monday.change(hour: 11 + i, min: 0))
        end

        reservation = build(:reservation, user: user, room: room, \
          starts_at: monday.change(hour: 13, min: 0),
          ends_at: monday.change(hour: 14, min: 0))

        expect(reservation).not_to be_valid
      end

      it 'is valid for admin with many reservations' do
        admin = create(:user, :admin)
        monday = Time.zone.now.next_occurring(:monday)
        5.times do |i|
          create(:reservation, user: admin, room: room, \
            starts_at: monday.change(hour: 10 + i, min: 0),
            ends_at: monday.change(hour: 11 + i, min: 0))
        end

        reservation = build(:reservation, user: admin, room: room, \
          starts_at: monday.change(hour: 15, min: 0),
          ends_at: monday.change(hour: 16, min: 0))

        expect(reservation).to be_valid
      end
    end

    describe 'advance_cancellation validation' do
      let(:user) { create(:user) }
      let(:room) { create(:room) }
      let(:monday) { Time.zone.now.next_occurring(:monday) }
      let :reservation do
        create(:reservation, user: user, room: room, \
          starts_at: monday.change(hour: 10, min: 0),
          ends_at: monday.change(hour: 11, min: 0))
      end

      it 'is valid when cancelled more than 60 min before' do
        reservation.cancelled_at = monday.change(hour: 8, min: 0)
        expect(reservation).to be_valid
      end

      it 'is invalid when cancelled less than 60 min before' do
        reservation.cancelled_at = monday.change(hour: 9, min: 30)
        expect(reservation).not_to be_valid
        expect(reservation.errors[:cancelled_at]).to be_present
      end

      it 'is valid for admin cancelling less than 60 min before' do
        admin_reservation = create(:reservation, \
          user: create(:user, :admin), room: room, \
          starts_at: monday.change(hour: 10, min: 0),
          ends_at: monday.change(hour: 11, min: 0))

        admin_reservation.cancelled_at = monday.change(hour: 9, min: 30)
        expect(admin_reservation).to be_valid
      end
    end
  end

  describe 'Factory' do
    it 'creates valid reservation' do
      reservation = build(:reservation)
      expect(reservation).to be_valid
    end

    it 'creates cancelled reservation' do
      reservation = build(:reservation, :cancelled)
      expect(reservation.cancelled_at).to be_present
    end

    it 'creates weekly recurring' do
      reservation = build(:reservation, :weekly)
      expect(reservation.recurring).to eq('weekly')
      expect(reservation.recurring_until).to be_present
    end

    it 'creates daily recurring' do
      reservation = build(:reservation, :daily)
      expect(reservation.recurring).to eq('daily')
      expect(reservation.recurring_until).to be_present
    end
  end
end

