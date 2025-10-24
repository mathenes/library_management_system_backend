# frozen_string_literal: true

require "rails_helper"

RSpec.describe ApiToken do
  let(:user) do
    User.create!(
      email: "test@example.com",
      password: "password123",
      password_confirmation: "password123"
    )
  end

  describe ".generate_for_user!" do
    it "generates a token in the format '<uid>:<raw>'" do
      token = described_class.generate_for_user!(user)

      expect(token).to match(/\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}:.+\z/)
    end

    it "stores the uid in the user record" do
      token = described_class.generate_for_user!(user)
      uid = token.split(":").first

      expect(user.reload.api_token_uid).to eq(uid)
    end

    it "stores a BCrypt digest (not the raw token)" do
      token = described_class.generate_for_user!(user)
      raw = token.split(":", 2).last

      expect(user.reload.api_token_digest).not_to eq(raw)
      expect(user.api_token_digest).to start_with("$2a$") # BCrypt signature
    end

    it "sets the expiration time" do
      expected_expiry = ApiToken::API_TOKEN_TTL.from_now

      described_class.generate_for_user!(user)

      expect(user.reload.api_token_expires_at).to be_within(1.second).of(expected_expiry)
    end

    it "accepts a custom expiration time" do
      custom_expiry = 1.hour.from_now

      described_class.generate_for_user!(user, expires_at: custom_expiry)

      expect(user.reload.api_token_expires_at).to be_within(1.second).of(custom_expiry)
    end

    it "generates unique tokens for multiple calls" do
      token1 = described_class.generate_for_user!(user)
      token2 = described_class.generate_for_user!(user)

      expect(token1).not_to eq(token2)
    end
  end

  describe ".find_user" do
    let!(:token) { described_class.generate_for_user!(user) }

    context "with a valid token" do
      it "returns the user" do
        found_user = described_class.find_user(token)

        expect(found_user).to eq(user)
      end
    end

    context "with an invalid token format" do
      it "returns nil for blank token" do
        expect(described_class.find_user("")).to be_nil
        expect(described_class.find_user(nil)).to be_nil
      end

      it "returns nil for token without colon" do
        expect(described_class.find_user("invalid-token")).to be_nil
      end

      it "returns nil for token with blank uid" do
        expect(described_class.find_user(":raw_token")).to be_nil
      end

      it "returns nil for token with blank raw part" do
        expect(described_class.find_user("uid:")).to be_nil
      end
    end

    context "with wrong uid" do
      it "returns nil" do
        wrong_token = "#{SecureRandom.uuid}:#{token.split(':').last}"

        expect(described_class.find_user(wrong_token)).to be_nil
      end
    end

    context "with wrong raw token" do
      it "returns nil" do
        wrong_token = "#{token.split(':').first}:wrong_raw_token"

        expect(described_class.find_user(wrong_token)).to be_nil
      end
    end

    context "with expired token" do
      it "returns nil" do
        user.update!(api_token_expires_at: 1.hour.ago)

        expect(described_class.find_user(token)).to be_nil
      end
    end

    context "with revoked token (cleared digest)" do
      it "returns nil when api_token_digest is nil" do
        user.update!(api_token_digest: nil)

        expect(described_class.find_user(token)).to be_nil
      end

      it "returns nil when api_token_digest is blank" do
        user.update!(api_token_digest: "")

        expect(described_class.find_user(token)).to be_nil
      end
    end

    context "with corrupted digest" do
      it "returns nil for invalid BCrypt hash" do
        user.update!(api_token_digest: "invalid_bcrypt_hash")

        expect(described_class.find_user(token)).to be_nil
      end

      it "returns nil for malformed BCrypt hash format" do
        user.update!(api_token_digest: "$2a$invalid")

        expect(described_class.find_user(token)).to be_nil
      end

      it "returns nil for empty string digest" do
        user.update!(api_token_digest: "")

        expect(described_class.find_user(token)).to be_nil
      end

      it "returns nil for plain text digest (not BCrypt)" do
        user.update!(api_token_digest: "just_plain_text_not_hashed")

        expect(described_class.find_user(token)).to be_nil
      end
    end

    context "when user is deleted" do
      it "returns nil" do
        user.destroy

        expect(described_class.find_user(token)).to be_nil
      end
    end
  end

  describe ".clear_for_user!" do
    before do
      described_class.generate_for_user!(user)
    end

    it "clears the api_token_uid" do
      described_class.clear_for_user!(user)

      expect(user.reload.api_token_uid).to be_nil
    end

    it "clears the api_token_digest" do
      described_class.clear_for_user!(user)

      expect(user.reload.api_token_digest).to be_nil
    end

    it "clears the api_token_expires_at" do
      described_class.clear_for_user!(user)

      expect(user.reload.api_token_expires_at).to be_nil
    end

    it "returns true on success" do
      result = described_class.clear_for_user!(user)

      expect(result).to be true
    end
  end

  describe "token lifecycle" do
    it "generates, validates, and clears tokens correctly" do
      # Generate
      token = described_class.generate_for_user!(user)
      expect(token).to be_present

      # Validate
      found = described_class.find_user(token)
      expect(found).to eq(user)

      # Clear
      described_class.clear_for_user!(user)

      # Cannot validate after clearing
      expect(described_class.find_user(token)).to be_nil
    end
  end

  describe "constants" do
    it "defines API_TOKEN_LENGTH" do
      expect(ApiToken::API_TOKEN_LENGTH).to eq(32)
    end

    it "defines API_TOKEN_TTL" do
      expect(ApiToken::API_TOKEN_TTL).to eq(3.days)
    end
  end
end
