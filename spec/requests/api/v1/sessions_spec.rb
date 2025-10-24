require 'rails_helper'

RSpec.describe "Api::V1::Sessions", type: :request do
  let(:user) { User.create!(email: 'test@example.com', password: 'password123', password_confirmation: 'password123') }

  describe "POST /api/v1/sign_in" do
    context "with valid credentials" do
      it "sets an auth cookie and returns success" do
        post "/api/v1/sign_in", params: {
          email: user.email,
          password: 'password123'
        }

        expect(response).to have_http_status(:created)
        expect(json_response).to include('message')
        expect(auth_cookie).to be_present

        # Verify the cookie works
        get "/api/v1/profile"
        expect(response).to have_http_status(:success)
      end
    end

    context "with invalid credentials" do
      it "returns unauthorized for wrong password" do
        post "/api/v1/sign_in", params: {
          email: user.email,
          password: 'wrongpassword'
        }

        expect(response).to have_http_status(:unauthorized)
        expect(json_response).to include('error')
      end

      it "returns unauthorized for non-existent user" do
        post "/api/v1/sign_in", params: {
          email: 'nonexistent@example.com',
          password: 'password123'
        }

        expect(response).to have_http_status(:unauthorized)
        expect(json_response).to include('error')
      end
    end
  end

  describe "DELETE /api/v1/sign_out" do
    it "clears the auth cookie" do
      # First sign in to get a cookie
      post "/api/v1/sign_in", params: {
        email: user.email,
        password: 'password123'
      }

      # Sign out
      delete "/api/v1/sign_out"
      expect(response).to have_http_status(:no_content)
      expect(response.cookies['api_token']).to be_nil

      # Try to access protected endpoint
      get "/api/v1/profile"
      expect(response).to have_http_status(:unauthorized)
    end

    it "returns unauthorized for invalid token" do
      delete "/api/v1/sign_out", headers: { 'Authorization' => "Bearer invalid_token" }
      expect(response).to have_http_status(:unauthorized)
    end
  end
end
