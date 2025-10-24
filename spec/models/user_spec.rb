require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'validations' do
    it { should have_many(:borrowings) }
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

  describe 'API token methods' do
    let(:user) do
      User.create!(
        email: 'test@example.com',
        password: 'password123',
        password_confirmation: 'password123'
      )
    end

    describe '#generate_api_token!' do
      it 'delegates to ApiToken.generate_for_user!' do
        expect(ApiToken).to receive(:generate_for_user!)
          .with(user, expires_at: anything)
          .and_return('uid:token')

        user.generate_api_token!
      end

      it 'returns a token string' do
        token = user.generate_api_token!

        expect(token).to be_a(String)
        expect(token).to include(':')
      end

      it 'accepts custom expiration time' do
        custom_expiry = 1.hour.from_now

        expect(ApiToken).to receive(:generate_for_user!)
          .with(user, expires_at: custom_expiry)
          .and_return('uid:token')

        user.generate_api_token!(expires_at: custom_expiry)
      end

      it 'updates user token fields' do
        user.generate_api_token!

        expect(user.reload.api_token_uid).to be_present
        expect(user.api_token_digest).to be_present
        expect(user.api_token_expires_at).to be_present
      end
    end

    describe '#clear_api_token!' do
      before do
        user.generate_api_token!
      end

      it 'delegates to ApiToken.clear_for_user!' do
        expect(ApiToken).to receive(:clear_for_user!).with(user)

        user.clear_api_token!
      end

      it 'clears all token fields' do
        user.clear_api_token!

        expect(user.reload.api_token_uid).to be_nil
        expect(user.api_token_digest).to be_nil
        expect(user.api_token_expires_at).to be_nil
      end
    end

    describe '#api_token_valid?' do
      context 'when user has a valid token' do
        before do
          user.generate_api_token!
        end

        it 'returns true' do
          expect(user.reload.api_token_valid?).to be true
        end
      end

      context 'when user has no token' do
        it 'returns false' do
          expect(user.api_token_valid?).to be false
        end
      end

      context 'when token is expired' do
        before do
          user.generate_api_token!
          user.update!(api_token_expires_at: 1.hour.ago)
        end

        it 'returns false' do
          expect(user.api_token_valid?).to be false
        end
      end

      context 'when token uid is missing' do
        before do
          user.generate_api_token!
          user.update!(api_token_uid: nil)
        end

        it 'returns false' do
          expect(user.api_token_valid?).to be false
        end
      end

      context 'when token digest is missing' do
        before do
          user.generate_api_token!
          user.update!(api_token_digest: nil)
        end

        it 'returns false' do
          expect(user.api_token_valid?).to be false
        end
      end

      context 'when token has no expiration' do
        before do
          user.generate_api_token!
          user.update!(api_token_expires_at: nil)
        end

        it 'returns true' do
          expect(user.api_token_valid?).to be true
        end
      end
    end
  end
end
