require "rails_helper"

RSpec.describe "Api::V1::BaseController", type: :request do
  let(:user) { User.create!(email: "test@example.com", password: "password123", password_confirmation: "password123") }

  describe "authentication" do
    context "with valid token cookie" do
      it "allows access to protected endpoints" do
        # Sign in to get a valid token cookie
        post "/api/v1/sign_in", params: {
          email: user.email,
          password: "password123"
        }

        expect(response).to have_http_status(:created)

        # Access protected endpoint with the cookie
        get "/api/v1/profile"
        expect(response).to have_http_status(:success)
        expect(json_attributes["email"]).to eq(user.email)
      end
    end

    context "without token cookie" do
      it "returns unauthorized for protected endpoints" do
        get "/api/v1/profile"
        expect(response).to have_http_status(:unauthorized)
        expect(json_response).to eq({ "error" => "Unauthorized" })
      end
    end

    context "with invalid token cookie" do
      it "returns unauthorized" do
        cookies[:api_token] = "invalid-uid:invalid-token"
        get "/api/v1/profile"
        expect(response).to have_http_status(:unauthorized)
        expect(json_response).to eq({ "error" => "Unauthorized" })
      end
    end

    context "with expired token" do
      it "returns unauthorized" do
        # Sign in to get a token
        post "/api/v1/sign_in", params: {
          email: user.email,
          password: "password123"
        }

        # Manually expire the token in the database
        user.update!(api_token_expires_at: 1.day.ago)

        get "/api/v1/profile"
        expect(response).to have_http_status(:unauthorized)
        expect(json_response).to eq({ "error" => "Unauthorized" })
      end
    end

    context "with revoked token" do
      it "returns unauthorized after sign out" do
        # Sign in
        post "/api/v1/sign_in", params: {
          email: user.email,
          password: "password123"
        }

        # Sign out (revokes token)
        delete "/api/v1/sign_out"
        expect(response).to have_http_status(:no_content)

        # Try to access protected endpoint with revoked token
        get "/api/v1/profile"
        expect(response).to have_http_status(:unauthorized)
        expect(json_response).to eq({ "error" => "Unauthorized" })
      end
    end

    context "with malformed token" do
      it "returns unauthorized for token without colon separator" do
        cookies[:api_token] = "malformed-token-without-separator"
        get "/api/v1/profile"
        expect(response).to have_http_status(:unauthorized)
        expect(json_response).to eq({ "error" => "Unauthorized" })
      end

      it "returns unauthorized for empty token" do
        cookies[:api_token] = ""
        get "/api/v1/profile"
        expect(response).to have_http_status(:unauthorized)
        expect(json_response).to eq({ "error" => "Unauthorized" })
      end

      it "returns unauthorized for token with empty parts" do
        cookies[:api_token] = ":"
        get "/api/v1/profile"
        expect(response).to have_http_status(:unauthorized)
        expect(json_response).to eq({ "error" => "Unauthorized" })
      end
    end
  end

  describe "current_api_user" do
    it "is nil when not authenticated" do
      get "/api/v1/profile"
      expect(response).to have_http_status(:unauthorized)
    end

    it "is set to the authenticated user" do
      post "/api/v1/sign_in", params: {
        email: user.email,
        password: "password123"
      }

      get "/api/v1/profile"
      expect(response).to have_http_status(:success)
      expect(json_attributes["email"]).to eq(user.email)
      expect(json_attributes["role"]).to eq("member")
    end
  end

  describe "render_unauthorized" do
    it "returns JSON error with 401 status" do
      get "/api/v1/profile"
      expect(response).to have_http_status(:unauthorized)
      expect(response.content_type).to match(/application\/json/)
      expect(json_response).to eq({ "error" => "Unauthorized" })
    end
  end
end
