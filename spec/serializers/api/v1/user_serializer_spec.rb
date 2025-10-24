# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::UserSerializer do
  let(:user) do
    User.create!(
      email: "test@example.com",
      password: "password123",
      password_confirmation: "password123",
      role: :librarian
    )
  end

  describe "default serialization (detailed view)" do
    subject(:serializer) { described_class.new(user) }
    let(:json_output) { serializer.serializable_hash }

    it "follows JSON:API format with data key" do
      expect(json_output).to have_key(:data)
    end

    it "includes id in data" do
      expect(json_output[:data][:id]).to eq(user.id.to_s)
    end

    it "includes type as user" do
      expect(json_output[:data][:type]).to eq(:user)
    end

    it "includes attributes hash" do
      expect(json_output[:data]).to have_key(:attributes)
    end

    it "includes email in attributes" do
      expect(json_output[:data][:attributes][:email]).to eq("test@example.com")
    end

    it "includes role in attributes" do
      expect(json_output[:data][:attributes][:role]).to eq("librarian")
    end

    it "does not include admin-only fields by default" do
      expect(json_output[:data][:attributes]).not_to have_key(:updated_at)
      expect(json_output[:data][:attributes]).not_to have_key(:api_token_expires_at)
    end

    it "does not expose sensitive fields" do
      expect(json_output[:data][:attributes]).not_to have_key(:encrypted_password)
      expect(json_output[:data][:attributes]).not_to have_key(:api_token_digest)
      expect(json_output[:data][:attributes]).not_to have_key(:api_token_uid)
    end
  end

  describe "detailed view serialization" do
    subject(:serializer) { described_class.new(user, params: { view: :detailed }) }
    let(:json_output) { serializer.serializable_hash }

    before do
      # Generate a token so we have api_token_expires_at
      user.generate_api_token!
      user.reload
    end

    it "includes created_at timestamp" do
      created_at = json_output[:data][:attributes][:created_at]
      expect(created_at).to be_present
      expect { DateTime.iso8601(created_at) }.not_to raise_error
    end
    it "includes updated_at timestamp" do
      updated_at = json_output[:data][:attributes][:updated_at]
      expect(updated_at).to be_present
      expect { DateTime.iso8601(updated_at) }.not_to raise_error
    end

    it "includes api_token_expires_at when present" do
      expires_at = json_output[:data][:attributes][:api_token_expires_at]
      expect(expires_at).to be_present
      expect { DateTime.iso8601(expires_at) }.not_to raise_error
    end

    it "handles nil api_token_expires_at gracefully" do
      user.update!(api_token_expires_at: nil)
      serializer = described_class.new(user, params: { view: :admin })
      json = serializer.serializable_hash

      expect(json[:data][:attributes][:api_token_expires_at]).to be_nil
    end
  end

  describe "multiple users serialization" do
    it "can serialize a collection" do
      user2 = User.create!(
        email: "user2@example.com",
        password: "password123",
        password_confirmation: "password123"
      )

      serializer = described_class.new([ user, user2 ])
      json_output = serializer.serializable_hash

      expect(json_output[:data]).to be_an(Array)
      expect(json_output[:data].length).to eq(2)
      expect(json_output[:data][0][:attributes][:email]).to eq("test@example.com")
      expect(json_output[:data][1][:attributes][:email]).to eq("user2@example.com")
    end
  end
end
