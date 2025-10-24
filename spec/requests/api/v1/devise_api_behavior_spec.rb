require 'rails_helper'

RSpec.describe 'Devise API behavior', type: :request do
  let!(:user) { User.create!(email: 'devise_api@example.com', password: 'password', password_confirmation: 'password') }

  describe 'unauthorized API requests' do
    it 'returns 401 JSON for protected endpoint' do
      get '/api/v1/profile'
      expect(response).to have_http_status(:unauthorized)
      expect(json_response).to include('error')
      expect(json_response['error']).to eq('Unauthorized')
    end
  end

  describe 'sign in sets api_token cookie and not rails session cookie' do
    it 'sets only api_token cookie on sign in' do
      post '/api/v1/sign_in', params: { email: user.email, password: 'password' }

      expect(response).to have_http_status(:created)

      # The test client exposes cookies in response.cookies
      expect(response.cookies['api_token']).to be_present

      # Rails session cookie key defined in application.rb was '_library_api_session'
      expect(response.cookies['_library_api_session']).to be_nil

      # Now the client should have the cookie, and subsequent request should succeed
      # In test environment, request helper shares cookie jar automatically
      get '/api/v1/profile'
      expect(response).to have_http_status(:success)
      expect(json_attributes['email']).to eq(user.email)
    end
  end
end
