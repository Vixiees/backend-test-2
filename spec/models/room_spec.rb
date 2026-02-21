require 'rails_helper'

RSpec.describe Room, type: :model do
  describe 'Associations' do
    it { is_expected.to have_many(:reservations).dependent(:destroy) }
    it { is_expected.to have_many(:users).through(:reservations) }
  end

  describe 'Validations' do
    describe 'presence validations' do
      it { is_expected.to validate_presence_of(:name) }
      it { is_expected.to validate_presence_of(:capacity) }
      it { is_expected.to validate_presence_of(:floor) }
    end

    describe 'length validations' do
      it { is_expected.to validate_length_of(:name).is_at_most(100) }
    end

    describe 'numericality validations' do
      it { is_expected.to validate_numericality_of(:capacity) \
        .is_greater_than(0) }
      it { is_expected.to validate_numericality_of(:floor) \
        .is_greater_than(0) }
    end
  end

  describe 'Factory' do
    it 'creates valid room' do
      room = build(:room)
      expect(room).to be_valid
    end

    it 'creates room with projector' do
      room = build(:room, :with_projector)
      expect(room.has_projector).to be true
    end

    it 'creates fully equipped room' do
      room = build(:room, :fully_equipped)
      expect(room.has_projector).to be true
      expect(room.has_video_conference).to be true
    end

    it 'creates small room' do
      room = build(:room, :small)
      expect(room.capacity).to eq(4)
    end

    it 'creates large room' do
      room = build(:room, :large)
      expect(room.capacity).to eq(20)
    end
  end
end

