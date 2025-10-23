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
end
