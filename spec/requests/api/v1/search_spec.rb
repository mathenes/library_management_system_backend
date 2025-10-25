require 'rails_helper'

RSpec.describe "Api::V1::Search", type: :request do
  let(:user) do
    User.create!(
      email: "books_user@example.com",
      password: "password123",
      password_confirmation: "password123",
      role: :member
    )
  end

  let!(:books) do
    [
      Book.create!(title: "The Great Gatsby", author: "F. Scott Fitzgerald", genre: "Fiction", isbn: "9780743273565", total_copies: 5),
      Book.create!(title: "1984", author: "George Orwell", genre: "Science Fiction", isbn: "9780451524935", total_copies: 6),
      Book.create!(title: "To Kill a Mockingbird", author: "Harper Lee", genre: "Fiction", isbn: "9780061120084", total_copies: 4),
      Book.create!(title: "Pride and Prejudice", author: "Jane Austen", genre: "Romance", isbn: "9780141439518", total_copies: 3)
    ]
  end

  def authenticate_user
    post "/api/v1/sign_in", params: {
      email: user.email,
      password: "password123"
    }
  end

  describe "GET /api/v1/search" do
    context "when authenticated" do
      before do
        user
        authenticate_user
      end

      context "searching by title" do
        it "returns books with exact title match" do
          get "/api/v1/search", params: { query: "The Great Gatsby" }

          expect(response).to have_http_status(:ok)
          titles = json_response['data'].map { |book| book['attributes']['title'] }
          expect(titles).to eq(["The Great Gatsby"])
        end

        it "returns books with partial title match" do
          get "/api/v1/search", params: { query: "Great" }

          expect(response).to have_http_status(:ok)
          titles = json_response['data'].map { |book| book['attributes']['title'] }
          expect(titles).to include("The Great Gatsby")
        end

        it "is case insensitive for title search" do
          get "/api/v1/search", params: { query: "great gatsby" }

          expect(response).to have_http_status(:ok)
          titles = json_response['data'].map { |book| book['attributes']['title'] }
          expect(titles).to include("The Great Gatsby")
        end
      end

      context "searching by author" do
        it "returns books with exact author match" do
          get "/api/v1/search", params: { query: "George Orwell" }

          expect(response).to have_http_status(:ok)
          authors = json_response['data'].map { |book| book['attributes']['author'] }
          expect(authors).to include("George Orwell")
        end

        it "returns books with partial author match" do
          get "/api/v1/search", params: { query: "Orwell" }

          expect(response).to have_http_status(:ok)
          authors = json_response['data'].map { |book| book['attributes']['author'] }
          expect(authors).to include("George Orwell")
        end

        it "is case insensitive for author search" do
          get "/api/v1/search", params: { query: "jane austen" }

          expect(response).to have_http_status(:ok)
          authors = json_response['data'].map { |book| book['attributes']['author'] }
          expect(authors).to include("Jane Austen")
        end
      end

      context "searching by genre" do
        it "returns books with genre containing search term" do
          get "/api/v1/search", params: { query: "Fiction" }

          expect(response).to have_http_status(:ok)
          genres = json_response['data'].map { |book| book['attributes']['genre'] }
          expect(genres).to all(include("Fiction"))
          expect(json_response['data'].length).to eq(3) # The Great Gatsby, To Kill a Mockingbird, and 1984
        end

        it "returns books with partial genre match" do
          get "/api/v1/search", params: { query: "Science" }

          expect(response).to have_http_status(:ok)
          genres = json_response['data'].map { |book| book['attributes']['genre'] }
          expect(genres).to include("Science Fiction")
        end
      end

      context "edge cases" do
        it "returns all books when query is empty" do
          get "/api/v1/search", params: { query: "" }

          expect(response).to have_http_status(:ok)
          expect(json_response['data'].length).to eq(4)
        end

        it "returns all books when query parameter is missing" do
          get "/api/v1/search"

          expect(response).to have_http_status(:ok)
          expect(json_response['data'].length).to eq(4)
        end

        it "returns empty results when no books match" do
          get "/api/v1/search", params: { query: "Nonexistent Book" }

          expect(response).to have_http_status(:ok)
          expect(json_response['data']).to be_empty
        end

        it "handles special characters in search query" do
          get "/api/v1/search", params: { query: "1984" }

          expect(response).to have_http_status(:ok)
          titles = json_response['data'].map { |book| book['attributes']['title'] }
          expect(titles).to include("1984")
        end
      end

      context "pagination" do
        it "includes pagination metadata in response" do
          get "/api/v1/search", params: { query: "Fiction" }

          expect(response).to have_http_status(:ok)
          expect(json_response['meta']).to include(
            'current_page', 'next_page', 'prev_page', 
            'total_pages', 'total_count', 'per_page'
          )
        end

        it "respects per_page parameter" do
          get "/api/v1/search", params: { query: "", per_page: 2 }

          expect(response).to have_http_status(:ok)
          expect(json_response['data'].length).to eq(2)
          expect(json_response['meta']['per_page']).to eq(2)
        end

        it "handles page parameter correctly" do
          get "/api/v1/search", params: { query: "", page: 2, per_page: 2 }

          expect(response).to have_http_status(:ok)
          expect(json_response['meta']['current_page']).to eq(2)
        end
      end

      context "response format" do
        it "returns books in correct JSON:API format" do
          get "/api/v1/search", params: { query: "The Great Gatsby" }

          expect(response).to have_http_status(:ok)
          book_data = json_response['data'].first
          
          expect(book_data).to include('id', 'type', 'attributes')
          expect(book_data['type']).to eq('book')
          expect(book_data['attributes']).to include(
            'title', 'author', 'genre', 'isbn', 'total_copies',
            'created_at', 'updated_at'
          )
        end
      end
    end

    context "when not authenticated" do
      it "returns unauthorized status" do
        get "/api/v1/search", params: { query: "The Great Gatsby" }

        expect(response).to have_http_status(:unauthorized)
        expect(json_response['error']).to eq("Unauthorized")
      end
    end
  end
end
