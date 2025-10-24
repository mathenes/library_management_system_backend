# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::V1::Books", type: :request do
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
      Book.create!(title: "Pride and Prejudice", author: "Jane Austen", genre: "Romance", isbn: "9780141439518", total_copies: 3),
      Book.create!(title: "The Catcher in the Rye", author: "J.D. Salinger", genre: "Fiction", isbn: "9780316769174", total_copies: 4),
      Book.create!(title: "Harry Potter", author: "J.K. Rowling", genre: "Fantasy", isbn: "9780590353427", total_copies: 8),
      Book.create!(title: "The Hobbit", author: "J.R.R. Tolkien", genre: "Fantasy", isbn: "9780547928227", total_copies: 5),
      Book.create!(title: "Fahrenheit 451", author: "Ray Bradbury", genre: "Science Fiction", isbn: "9781451673319", total_copies: 4),
      Book.create!(title: "Jane Eyre", author: "Charlotte Brontë", genre: "Romance", isbn: "9780141441146", total_copies: 3),
      Book.create!(title: "The Lord of the Rings", author: "J.R.R. Tolkien", genre: "Fantasy", isbn: "9780544003415", total_copies: 7),
      Book.create!(title: "Animal Farm", author: "George Orwell", genre: "Fiction", isbn: "9780451526342", total_copies: 5),
      Book.create!(title: "Brave New World", author: "Aldous Huxley", genre: "Science Fiction", isbn: "9780060850524", total_copies: 4),
      Book.create!(title: "Wuthering Heights", author: "Emily Brontë", genre: "Romance", isbn: "9780141439556", total_copies: 3),
      Book.create!(title: "The Alchemist", author: "Paulo Coelho", genre: "Fiction", isbn: "9780062315007", total_copies: 5),
      Book.create!(title: "Moby-Dick", author: "Herman Melville", genre: "Adventure", isbn: "9781503280786", total_copies: 3)
    ]
  end

  def authenticate_user
    post "/api/v1/sign_in", params: {
      email: user.email,
      password: "password123"
    }
  end

  describe "GET /api/v1/books" do
    context "when authenticated" do
      before do
        user
        authenticate_user
      end

      context "without pagination parameters" do
        before { get "/api/v1/books" }

        it "returns http success" do
          expect(response).to have_http_status(:success)
        end

        it "returns a list of books" do
          expect(json_response['data']).to be_an(Array)
        end

        it "returns 10 books by default" do
          expect(json_response['data'].length).to eq(10)
        end

        it "includes pagination metadata" do
          meta = json_response['meta']
          expect(meta).to include(
            'current_page' => 1,
            'total_pages' => 2,
            'total_count' => 15,
            'per_page' => 10
          )
        end

        it "returns books with correct JSON:API structure" do
          first_book = json_response['data'].first
          expect(first_book).to have_key('id')
          expect(first_book).to have_key('type')
          expect(first_book).to have_key('attributes')
          expect(first_book['type']).to eq('book')
        end

        it "includes all book attributes" do
          attributes = json_response['data'].first['attributes']
          expect(attributes).to include(
            'title',
            'author',
            'genre',
            'isbn',
            'total_copies',
            'created_at',
            'updated_at'
          )
        end

        it "returns the first book correctly" do
          first_book_attrs = json_response['data'].first['attributes']
          expect(first_book_attrs['title']).to eq("The Great Gatsby")
          expect(first_book_attrs['author']).to eq("F. Scott Fitzgerald")
          expect(first_book_attrs['genre']).to eq("Fiction")
          expect(first_book_attrs['isbn']).to eq("9780743273565")
          expect(first_book_attrs['total_copies']).to eq(5)
        end
      end

      context "with page parameter" do
        before { get "/api/v1/books", params: { page: 2 } }

        it "returns the second page" do
          expect(json_response['meta']['current_page']).to eq(2)
        end

        it "returns remaining books" do
          expect(json_response['data'].length).to eq(5)
        end

        it "indicates next and previous pages" do
          meta = json_response['meta']
          expect(meta['prev_page']).to eq(1)
          expect(meta['next_page']).to be_nil
        end
      end

      context "with per_page parameter" do
        before { get "/api/v1/books", params: { per_page: 5 } }

        it "returns the specified number of books" do
          expect(json_response['data'].length).to eq(5)
        end

        it "updates pagination metadata" do
          meta = json_response['meta']
          expect(meta['per_page']).to eq(5)
          expect(meta['total_pages']).to eq(3)
        end
      end

      context "with custom per_page and page parameters" do
        before { get "/api/v1/books", params: { page: 2, per_page: 7 } }

        it "returns the correct page with custom page size" do
          expect(json_response['data'].length).to eq(7)
          expect(json_response['meta']['current_page']).to eq(2)
          expect(json_response['meta']['per_page']).to eq(7)
        end
      end

      context "with per_page exceeding maximum" do
        before { get "/api/v1/books", params: { per_page: 200 } }

        it "caps per_page at maximum allowed (100)" do
          expect(json_response['meta']['per_page']).to eq(100)
        end

        it "returns all books if total is less than max" do
          expect(json_response['data'].length).to eq(15)
        end
      end

      context "with invalid per_page parameter" do
        before { get "/api/v1/books", params: { per_page: 0 } }

        it "uses default per_page" do
          expect(json_response['meta']['per_page']).to eq(10)
        end
      end

      context "with negative per_page parameter" do
        before { get "/api/v1/books", params: { per_page: -5 } }

        it "uses default per_page" do
          expect(json_response['meta']['per_page']).to eq(10)
        end
      end

      context "when requesting a page beyond the last page" do
        before { get "/api/v1/books", params: { page: 999 } }

        it "returns an empty array" do
          expect(json_response['data']).to be_empty
        end

        it "still includes pagination metadata" do
          meta = json_response['meta']
          expect(meta['current_page']).to eq(999)
          expect(meta['total_pages']).to eq(2)
        end
      end
    end

    context "when not authenticated" do
      before { get "/api/v1/books" }

      it "returns unauthorized status" do
        expect(response).to have_http_status(:unauthorized)
      end

      it "returns an error message" do
        expect(json_response['error']).to eq("Unauthorized")
      end

      it "does not return books data" do
        expect(json_response).not_to have_key('data')
      end
    end

    context "with expired token" do
      before do
        token = user.generate_api_token!
        user.update!(api_token_expires_at: 1.hour.ago)
        cookies[:api_token] = token
        get "/api/v1/books"
      end

      it "returns unauthorized status" do
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "with invalid token" do
      before do
        cookies[:api_token] = "invalid:token"
        get "/api/v1/books"
      end

      it "returns unauthorized status" do
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
