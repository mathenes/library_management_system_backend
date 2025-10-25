require 'rails_helper'

RSpec.describe "Api::V1::Registrations", type: :request do
  describe "POST /api/v1/sign_up" do
    let(:valid_params) do
      {
        email: 'newuser@example.com',
        password: 'password123',
        password_confirmation: 'password123'
      }
    end

    context "with valid parameters" do
      it "creates a new user" do
        expect {
          post "/api/v1/sign_up", params: valid_params
        }.to change(User, :count).by(1)

        expect(response).to have_http_status(:created)
        expect(json_response).to include(
          'id',
          'email',
          'role'
        )
        expect(json_response['email']).to eq('newuser@example.com')
        expect(json_response['role']).to eq('member')
      end
    end

    context "with invalid parameters" do
      it "returns error for missing password confirmation" do
        post "/api/v1/sign_up", params: valid_params.except(:password_confirmation)

        expect(response).to have_http_status(:unprocessable_content)
        expect(json_response).to have_key('errors')
      end

      it "returns error for mismatched password confirmation" do
        post "/api/v1/sign_up", params: valid_params.merge(
          password_confirmation: 'different'
        )

        expect(response).to have_http_status(:unprocessable_content)
        expect(json_response).to have_key('errors')
      end

      it "returns error for duplicate email" do
        User.create!(valid_params)
        post "/api/v1/sign_up", params: valid_params

        expect(response).to have_http_status(:unprocessable_content)
        expect(json_response['errors']).to include(/Email has already been taken/)
      end
    end

    context "security" do
      it "ignores role parameter and assigns default role" do
        post "/api/v1/sign_up", params: valid_params.merge(role: 'admin')

        expect(response).to have_http_status(:created)
        expect(json_response['role']).to eq('member')

        user = User.find(json_response['id'])
        expect(user.role).to eq('member')
      end
    end
  end
end
