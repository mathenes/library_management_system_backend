# frozen_string_literal: true

# Shared examples for API authentication and authorization testing
#
# Usage:
#
#   # For endpoints that require any authenticated user
#   include_examples "authenticated endpoint", :get, "/api/v1/books"
#
#   # For endpoints that require librarian role
#   include_examples "librarian only endpoint", :post, "/api/v1/books", -> { valid_book_params }
#
#   # For individual authentication scenarios
#   include_examples "requires authentication", :get, "/api/v1/profile"
#   include_examples "requires librarian role", :delete, "/api/v1/books/1"
#   include_examples "rejects expired token", :get, "/api/v1/books"
#   include_examples "rejects invalid token", :get, "/api/v1/books"
#
# Parameters:
#   - http_method: HTTP method symbol (:get, :post, :put, :patch, :delete)
#   - path_template: String path or Proc that returns a path
#   - params_block: Optional Proc that returns request parameters hash

RSpec.shared_examples "requires authentication" do |http_method, path_template, params_block = nil|
  context "when not authenticated" do
    it "returns unauthorized status" do
      path = path_template.is_a?(Proc) ? instance_exec(&path_template) : path_template
      request_params = params_block ? instance_exec(&params_block) : {}

      send(http_method, path, params: request_params)

      expect(response).to have_http_status(:unauthorized)
    end

    it "returns an error message" do
      path = path_template.is_a?(Proc) ? instance_exec(&path_template) : path_template
      request_params = params_block ? instance_exec(&params_block) : {}

      send(http_method, path, params: request_params)

      expect(json_response['error']).to eq("Unauthorized")
    end

    it "does not return data" do
      path = path_template.is_a?(Proc) ? instance_exec(&path_template) : path_template
      request_params = params_block ? instance_exec(&params_block) : {}

      send(http_method, path, params: request_params)

      expect(json_response).not_to have_key('data')
    end
  end
end

RSpec.shared_examples "requires librarian role" do |http_method, path_template, params_block = nil|
  context "when authenticated as member (non-librarian)" do
    let(:member_user) do
      User.create!(
        email: "member@example.com",
        password: "password123",
        password_confirmation: "password123",
        role: :member
      )
    end

    before do
      post "/api/v1/sign_in", params: {
        email: member_user.email,
        password: "password123"
      }
    end

    it "returns forbidden status" do
      path = path_template.is_a?(Proc) ? instance_exec(&path_template) : path_template
      request_params = params_block ? instance_exec(&params_block) : {}

      send(http_method, path, params: request_params)

      expect(response).to have_http_status(:forbidden)
    end

    it "returns a forbidden error message" do
      path = path_template.is_a?(Proc) ? instance_exec(&path_template) : path_template
      request_params = params_block ? instance_exec(&params_block) : {}

      send(http_method, path, params: request_params)

      expect(json_response['error']).to eq("Forbidden access")
    end

    it "does not return data" do
      path = path_template.is_a?(Proc) ? instance_exec(&path_template) : path_template
      request_params = params_block ? instance_exec(&params_block) : {}

      send(http_method, path, params: request_params)

      expect(json_response).not_to have_key('data')
    end
  end
end

RSpec.shared_examples "rejects expired token" do |http_method, path_template, params_block = nil|
  context "with expired token" do
    let(:user_with_expired_token) do
      User.create!(
        email: "expired_token@example.com",
        password: "password123",
        password_confirmation: "password123",
        role: :librarian
      )
    end

    before do
      token = user_with_expired_token.generate_api_token!
      user_with_expired_token.update!(api_token_expires_at: 1.hour.ago)
      cookies[:api_token] = token
    end

    it "returns unauthorized status" do
      path = path_template.is_a?(Proc) ? instance_exec(&path_template) : path_template
      request_params = params_block ? instance_exec(&params_block) : {}

      send(http_method, path, params: request_params)

      expect(response).to have_http_status(:unauthorized)
    end
  end
end

RSpec.shared_examples "rejects invalid token" do |http_method, path_template, params_block = nil|
  context "with invalid token" do
    before do
      cookies[:api_token] = "invalid:token"
    end

    it "returns unauthorized status" do
      path = path_template.is_a?(Proc) ? instance_exec(&path_template) : path_template
      request_params = params_block ? instance_exec(&params_block) : {}

      send(http_method, path, params: request_params)

      expect(response).to have_http_status(:unauthorized)
    end
  end
end

RSpec.shared_examples "authenticated endpoint" do |http_method, path_template, params_block = nil|
  include_examples "requires authentication", http_method, path_template, params_block
  include_examples "rejects expired token", http_method, path_template, params_block
  include_examples "rejects invalid token", http_method, path_template, params_block
end

RSpec.shared_examples "librarian only endpoint" do |http_method, path_template, params_block = nil|
  include_examples "requires authentication", http_method, path_template, params_block
  include_examples "requires librarian role", http_method, path_template, params_block
  include_examples "rejects expired token", http_method, path_template, params_block
  include_examples "rejects invalid token", http_method, path_template, params_block
end
