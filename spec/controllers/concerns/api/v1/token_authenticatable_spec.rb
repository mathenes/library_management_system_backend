require "rails_helper"

RSpec.describe Api::V1::TokenAuthenticatable, type: :controller do
  controller(ActionController::API) do
    include ActionController::Cookies
    include Api::V1::TokenAuthenticatable

    def set_cookie
      set_token_cookie(params[:token])
      head :ok
    end

    def get_cookie
      render json: { token: token_from_cookie }
    end

    def delete_cookie
      remove_token_cookie
      head :ok
    end
  end

  before do
    routes.draw do
      post "set_cookie" => "anonymous#set_cookie"
      get "get_cookie" => "anonymous#get_cookie"
      delete "delete_cookie" => "anonymous#delete_cookie"
    end
  end

  let(:test_token) { "test-uuid:test-random-token" }

  describe "#set_token_cookie" do
    context "cookie attributes" do
      before { post :set_cookie, params: { token: test_token } }

      let(:cookie_options) { response.request.cookie_jar.instance_variable_get(:@set_cookies)["api_token"] }

      it "sets an encrypted cookie value" do
        expect(cookie_options[:value]).to be_present
        expect(cookie_options[:value]).not_to include(test_token) # Should be encrypted
      end

      it "sets httponly flag to true" do
        expect(cookie_options[:httponly]).to be true
      end

      it "sets same_site to lax for CSRF protection" do
        expect(cookie_options[:same_site]).to eq(:lax)
      end

      it "sets expiration to match ApiToken::API_TOKEN_TTL" do
        expect(cookie_options[:expires]).to be_within(5.seconds).of(ApiToken::API_TOKEN_TTL.from_now)
      end

      it "sets path to root" do
        expect(cookie_options[:path]).to eq("/")
      end
    end

    context "in development environment" do
      before do
        allow(Rails.env).to receive(:production?).and_return(false)
        post :set_cookie, params: { token: test_token }
      end

      it "sets secure flag to false" do
        cookie_options = response.request.cookie_jar.instance_variable_get(:@set_cookies)["api_token"]
        expect(cookie_options[:secure]).to be false
      end
    end

    context "in production environment" do
      before do
        allow(Rails.env).to receive(:production?).and_return(true)
        post :set_cookie, params: { token: test_token }
      end

      it "sets secure flag to true for HTTPS-only" do
        cookie_options = response.request.cookie_jar.instance_variable_get(:@set_cookies)["api_token"]
        expect(cookie_options[:secure]).to be true
      end
    end
  end

  describe "#token_from_cookie" do
    it "retrieves the encrypted token from cookie" do
      # Set the cookie first
      post :set_cookie, params: { token: test_token }

      # Retrieve it
      get :get_cookie
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["token"]).to eq(test_token)
    end

    it "returns nil when no cookie is set" do
      get :get_cookie
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["token"]).to be_nil
    end
  end

  describe "#remove_token_cookie" do
    it "deletes the cookie" do
      # Set a cookie first
      post :set_cookie, params: { token: test_token }
      expect(response.cookies["api_token"]).to be_present

      # Delete it - need to make a new request to see the effect
      delete :delete_cookie
      expect(response).to have_http_status(:ok)

      expect(response.cookies["api_token"]).to be_nil
    end

    it "handles deleting non-existent cookie gracefully" do
      delete :delete_cookie
      expect(response).to have_http_status(:ok)
    end
  end

  describe "cookie encryption" do
    it "decrypts the token correctly when retrieved" do
      post :set_cookie, params: { token: test_token }

      # Verify decryption works
      get :get_cookie
      decrypted_token = JSON.parse(response.body)["token"]
      expect(decrypted_token).to eq(test_token)
    end
  end
end
