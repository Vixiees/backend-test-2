require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'Associations' do
    it { is_expected.to have_many(:reservations).dependent(:destroy) }
    it { is_expected.to have_many(:rooms).through(:reservations) }
  end

  describe 'Validations' do
    describe 'presence validations' do
      it { is_expected.to validate_presence_of(:name) }
      it { is_expected.to validate_presence_of(:department) }
      it { is_expected.to validate_presence_of(:max_capacity_allowed) }
      it { is_expected.to validate_presence_of(:email) }
    end

    describe 'length validations' do
      it { is_expected.to validate_length_of(:name).is_at_most(100) }
      it { is_expected.to validate_length_of(:department).is_at_most(100) }
    end

    describe 'numericality validations' do
      it { is_expected.to validate_numericality_of(:max_capacity_allowed) \
        .is_greater_than(0) }
    end

    describe 'email format validation' do
      let(:user) { build(:user) }

      it 'accepts valid email' do
        user.email = 'test@example.com'
        expect(user).to be_valid
      end

      it 'rejects invalid email' do
        user.email = 'invalid-email'
        expect(user).not_to be_valid
      end

      it 'rejects email without domain' do
        user.email = 'test@'
        expect(user).not_to be_valid
      end
    end

    describe 'email uniqueness validation' do
      let(:user) { create(:user) }

      it 'is invalid when email already exists' do
        duplicate = build(:user, email: user.email)
        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:email]).to include("has already been taken")
      end

      it 'is valid when email is unique' do
        user
        another = build(:user, email: 'another@example.com')
        expect(another).to be_valid
      end
    end
  end

  describe 'Factory' do
    it 'creates valid user' do
      user = build(:user)
      expect(user).to be_valid
    end

    it 'creates admin user' do
      admin = build(:user, :admin)
      expect(admin.is_admin).to be true
    end

    it 'creates limited user' do
      limited = build(:user, :limited)
      expect(limited.max_capacity_allowed).to eq(5)
    end
  end
end

