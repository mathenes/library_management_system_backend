# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::Profile", type: :request do
  let(:user) do
    User.create!(
      email: "profile@example.com",
      password: "password123",
      password_confirmation: "password123",
      role: :member
    )
  end

  describe "GET /api/v1/profile" do
    context "when authenticated" do
      before do
        # Create the user first
        user

        # Sign in to get a valid token cookie
        post "/api/v1/sign_in", params: {
          email: "profile@example.com",
          password: "password123"
        }

        # Access profile endpoint with the cookie
        get "/api/v1/profile"
      end

      it "returns http success" do
        expect(response).to have_http_status(:success)
      end

      it "returns the current user's profile" do
        expect(json_attributes['email']).to eq("profile@example.com")
        expect(json_attributes['role']).to eq("member")
        expect(json_id.to_i).to eq(user.id)
      end

      it "does not expose sensitive fields" do
        expect(json_attributes).not_to have_key('encrypted_password')
        expect(json_attributes).not_to have_key('api_token_digest')
        expect(json_attributes).not_to have_key('api_token_uid')
      end
    end

    context "when not authenticated" do
      before { get "/api/v1/profile" }

      it "returns unauthorized status" do
        expect(response).to have_http_status(:unauthorized)
      end

      it "returns an error message" do
        expect(json_response['error']).to eq("Unauthorized")
      end
    end

    context "with expired token" do
      before do
        # Generate token and then expire it
        token = user.generate_api_token!
        user.update!(api_token_expires_at: 1.hour.ago)

        # Manually set the expired cookie
        cookies[:api_token] = token
        get "/api/v1/profile"
      end

      it "returns unauthorized status" do
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "with invalid token" do
      before do
        cookies[:api_token] = "invalid:token"
        get "/api/v1/profile"
      end

      it "returns unauthorized status" do
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
