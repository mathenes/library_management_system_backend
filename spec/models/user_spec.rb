require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:email) }
    it { should validate_uniqueness_of(:email).case_insensitive }
    it { should define_enum_for(:role).with_values(member: 0, librarian: 1) }
  end

  describe 'defaults' do
    it 'sets role to member by default' do
      user = User.new
      expect(user.role).to eq('member')
    end
  end

  describe 'password validations' do
    # Devise's :validatable adds presence/confirmation/length validations
    it { should validate_presence_of(:password).on(:create) }
    it { should validate_confirmation_of(:password) }
    it { should validate_length_of(:password).is_at_least(6).on(:create) }

    it 'requires password_confirmation on create' do
      user = User.new(email: 'user@example.com', password: 'password123')
      expect(user).not_to be_valid
      expect(user.errors[:password_confirmation]).to be_present
    end
  end
end
