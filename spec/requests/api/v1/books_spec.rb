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

    include_examples "authenticated endpoint", :get, "/api/v1/books"
  end

  describe "POST /api/v1/books" do
    let(:librarian) do
      User.create!(
        email: "librarian@example.com",
        password: "password123",
        password_confirmation: "password123",
        role: :librarian
      )
    end

    let(:valid_book_params) do
      {
        book: {
          title: "New Book",
          author: "New Author",
          genre: "Fiction",
          isbn: "9780123456789",
          total_copies: 10
        }
      }
    end

    def authenticate_librarian
      post "/api/v1/sign_in", params: {
        email: librarian.email,
        password: "password123"
      }
    end

    include_examples "librarian only endpoint", :post, "/api/v1/books", -> { valid_book_params }

    context "when authenticated as librarian" do
      before do
        librarian
        authenticate_librarian
      end

      context "with valid parameters" do
        it "creates a new book" do
          expect {
            post "/api/v1/books", params: valid_book_params
          }.to change(Book, :count).by(1)
        end

        it "returns http success" do
          post "/api/v1/books", params: valid_book_params
          expect(response).to have_http_status(:success)
        end

        it "returns the created book with JSON:API structure" do
          post "/api/v1/books", params: valid_book_params
          expect(json_response['data']).to have_key('id')
          expect(json_response['data']).to have_key('type')
          expect(json_response['data']).to have_key('attributes')
          expect(json_response['data']['type']).to eq('book')
        end

        it "returns the book with correct attributes" do
          post "/api/v1/books", params: valid_book_params
          attributes = json_response['data']['attributes']
          expect(attributes['title']).to eq("New Book")
          expect(attributes['author']).to eq("New Author")
          expect(attributes['genre']).to eq("Fiction")
          expect(attributes['isbn']).to eq("9780123456789")
          expect(attributes['total_copies']).to eq(10)
        end

        it "persists the book to the database" do
          post "/api/v1/books", params: valid_book_params
          book = Book.last
          expect(book.title).to eq("New Book")
          expect(book.author).to eq("New Author")
          expect(book.genre).to eq("Fiction")
          expect(book.isbn).to eq("9780123456789")
          expect(book.total_copies).to eq(10)
        end
      end

      context "with invalid parameters" do
        context "when title is missing" do
          before do
            post "/api/v1/books", params: {
              book: valid_book_params[:book].except(:title)
            }
          end

          it "does not create a new book" do
            expect(Book.where(isbn: "9780123456789")).not_to exist
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to include("Title can't be blank")
          end
        end

        context "when author is missing" do
          before do
            post "/api/v1/books", params: {
              book: valid_book_params[:book].except(:author)
            }
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to include("Author can't be blank")
          end
        end

        context "when isbn is missing" do
          before do
            post "/api/v1/books", params: {
              book: valid_book_params[:book].except(:isbn)
            }
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to include("Isbn can't be blank")
          end
        end

        context "when isbn is invalid" do
          before do
            post "/api/v1/books", params: {
              book: valid_book_params[:book].merge(isbn: "invalid-isbn")
            }
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to include("Isbn must be a valid ISBN-10 or ISBN-13 format")
          end
        end

        context "when isbn already exists" do
          before do
            Book.create!(
              title: "Existing Book",
              author: "Existing Author",
              isbn: "9780123456789",
              total_copies: 5
            )
            post "/api/v1/books", params: valid_book_params
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to include("Isbn has already been taken")
          end
        end

        context "when total_copies is missing" do
          before do
            post "/api/v1/books", params: {
              book: valid_book_params[:book].except(:total_copies)
            }
          end

          it "creates the book with default value" do
            expect(response).to have_http_status(:success)
          end

          it "uses default value of 1 for total_copies" do
            expect(json_response['data']['attributes']['total_copies']).to eq(1)
          end
        end

        context "when total_copies is negative" do
          before do
            post "/api/v1/books", params: {
              book: valid_book_params[:book].merge(total_copies: -1)
            }
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to include("Total copies must be greater than or equal to 0")
          end
        end

        context "when total_copies is not an integer" do
          before do
            post "/api/v1/books", params: {
              book: valid_book_params[:book].merge(total_copies: 5.5)
            }
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to include("Total copies must be an integer")
          end
        end

        context "with multiple validation errors" do
          before do
            post "/api/v1/books", params: {
              book: {
                genre: "Fiction",
                total_copies: -5
              }
            }
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns all validation errors" do
            errors = json_response['errors']
            expect(errors).to include("Title can't be blank")
            expect(errors).to include("Author can't be blank")
            expect(errors).to include("Isbn can't be blank")
            expect(errors).to include("Total copies must be greater than or equal to 0")
          end
        end
      end
    end
  end

  describe "PATCH/PUT /api/v1/books/:id" do
    let(:librarian) do
      User.create!(
        email: "librarian_update@example.com",
        password: "password123",
        password_confirmation: "password123",
        role: :librarian
      )
    end

    let!(:existing_book) do
      Book.create!(
        title: "Original Title",
        author: "Original Author",
        genre: "Original Genre",
        isbn: "9780111111111",
        total_copies: 5
      )
    end

    let(:update_params) do
      {
        book: {
          title: "Updated Title",
          author: "Updated Author",
          genre: "Updated Genre",
          total_copies: 10
        }
      }
    end

    def authenticate_librarian
      post "/api/v1/sign_in", params: {
        email: librarian.email,
        password: "password123"
      }
    end

    include_examples "librarian only endpoint", :patch, -> { "/api/v1/books/#{existing_book.id}" }, -> { update_params }

    context "when authenticated as librarian" do
      before do
        librarian
        authenticate_librarian
      end

      context "with valid parameters" do
        it "updates the book" do
          patch "/api/v1/books/#{existing_book.id}", params: update_params
          existing_book.reload
          expect(existing_book.title).to eq("Updated Title")
          expect(existing_book.author).to eq("Updated Author")
          expect(existing_book.genre).to eq("Updated Genre")
          expect(existing_book.total_copies).to eq(10)
        end

        it "returns http success" do
          patch "/api/v1/books/#{existing_book.id}", params: update_params
          expect(response).to have_http_status(:success)
        end

        it "returns the updated book with JSON:API structure" do
          patch "/api/v1/books/#{existing_book.id}", params: update_params
          expect(json_response['data']).to have_key('id')
          expect(json_response['data']).to have_key('type')
          expect(json_response['data']).to have_key('attributes')
          expect(json_response['data']['type']).to eq('book')
        end

        it "returns the book with updated attributes" do
          patch "/api/v1/books/#{existing_book.id}", params: update_params
          attributes = json_response['data']['attributes']
          expect(attributes['title']).to eq("Updated Title")
          expect(attributes['author']).to eq("Updated Author")
          expect(attributes['genre']).to eq("Updated Genre")
          expect(attributes['total_copies']).to eq(10)
        end

        it "keeps the same ISBN" do
          patch "/api/v1/books/#{existing_book.id}", params: update_params
          attributes = json_response['data']['attributes']
          expect(attributes['isbn']).to eq("9780111111111")
        end

        it "does not change the book count" do
          expect {
            patch "/api/v1/books/#{existing_book.id}", params: update_params
          }.not_to change(Book, :count)
        end
      end

      context "with partial updates" do
        it "updates only the title" do
          patch "/api/v1/books/#{existing_book.id}", params: {
            book: { title: "Only Title Changed" }
          }
          existing_book.reload
          expect(existing_book.title).to eq("Only Title Changed")
          expect(existing_book.author).to eq("Original Author")
          expect(existing_book.genre).to eq("Original Genre")
        end

        it "updates only the total_copies" do
          patch "/api/v1/books/#{existing_book.id}", params: {
            book: { total_copies: 20 }
          }
          existing_book.reload
          expect(existing_book.total_copies).to eq(20)
          expect(existing_book.title).to eq("Original Title")
        end

        it "updates only the genre" do
          patch "/api/v1/books/#{existing_book.id}", params: {
            book: { genre: "Mystery" }
          }
          existing_book.reload
          expect(existing_book.genre).to eq("Mystery")
          expect(existing_book.author).to eq("Original Author")
        end
      end

      context "with invalid parameters" do
        context "when title is blank" do
          before do
            patch "/api/v1/books/#{existing_book.id}", params: {
              book: { title: "" }
            }
          end

          it "does not update the book" do
            existing_book.reload
            expect(existing_book.title).to eq("Original Title")
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to include("Title can't be blank")
          end
        end

        context "when author is blank" do
          before do
            patch "/api/v1/books/#{existing_book.id}", params: {
              book: { author: "" }
            }
          end

          it "does not update the book" do
            existing_book.reload
            expect(existing_book.author).to eq("Original Author")
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to include("Author can't be blank")
          end
        end

        context "when isbn is invalid" do
          before do
            patch "/api/v1/books/#{existing_book.id}", params: {
              book: { isbn: "invalid-isbn" }
            }
          end

          it "does not update the book" do
            existing_book.reload
            expect(existing_book.isbn).to eq("9780111111111")
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to include("Isbn must be a valid ISBN-10 or ISBN-13 format")
          end
        end

        context "when isbn is duplicated with another book" do
          let!(:another_book) do
            Book.create!(
              title: "Another Book",
              author: "Another Author",
              isbn: "9780222222222",
              total_copies: 3
            )
          end

          before do
            patch "/api/v1/books/#{existing_book.id}", params: {
              book: { isbn: "9780222222222" }
            }
          end

          it "does not update the book" do
            existing_book.reload
            expect(existing_book.isbn).to eq("9780111111111")
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to include("Isbn has already been taken")
          end
        end

        context "when total_copies is negative" do
          before do
            patch "/api/v1/books/#{existing_book.id}", params: {
              book: { total_copies: -1 }
            }
          end

          it "does not update the book" do
            existing_book.reload
            expect(existing_book.total_copies).to eq(5)
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to include("Total copies must be greater than or equal to 0")
          end
        end

        context "when total_copies is not an integer" do
          before do
            patch "/api/v1/books/#{existing_book.id}", params: {
              book: { total_copies: 5.5 }
            }
          end

          it "does not update the book" do
            existing_book.reload
            expect(existing_book.total_copies).to eq(5)
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to include("Total copies must be an integer")
          end
        end

        context "with multiple validation errors" do
          before do
            patch "/api/v1/books/#{existing_book.id}", params: {
              book: {
                title: "",
                author: "",
                total_copies: -5
              }
            }
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns all validation errors" do
            errors = json_response['errors']
            expect(errors).to include("Title can't be blank")
            expect(errors).to include("Author can't be blank")
            expect(errors).to include("Total copies must be greater than or equal to 0")
          end
        end
      end

      context "when book does not exist" do
        before do
          patch "/api/v1/books/99999", params: update_params
        end

        it "returns not found status" do
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end

  describe "DELETE /api/v1/books/:id" do
    let(:librarian) do
      User.create!(
        email: "librarian_delete@example.com",
        password: "password123",
        password_confirmation: "password123",
        role: :librarian
      )
    end

    let!(:book_to_delete) do
      Book.create!(
        title: "Book to Delete",
        author: "Delete Author",
        genre: "Test Genre",
        isbn: "9780333333333",
        total_copies: 3
      )
    end

    def authenticate_librarian
      post "/api/v1/sign_in", params: {
        email: librarian.email,
        password: "password123"
      }
    end

    include_examples "librarian only endpoint", :delete, -> { "/api/v1/books/#{book_to_delete.id}" }

    context "when authenticated as librarian" do
      before do
        librarian
        authenticate_librarian
      end

      context "with existing book" do
        it "deletes the book" do
          expect {
            delete "/api/v1/books/#{book_to_delete.id}"
          }.to change(Book, :count).by(-1)
        end

        it "returns ok status" do
          delete "/api/v1/books/#{book_to_delete.id}"
          expect(response).to have_http_status(:ok)
        end

        it "returns no content in body" do
          delete "/api/v1/books/#{book_to_delete.id}"
          expect(response.body).to be_empty
        end

        it "removes the book from the database" do
          book_id = book_to_delete.id
          delete "/api/v1/books/#{book_id}"
          expect(Book.find_by(id: book_id)).to be_nil
        end

        it "actually destroys the record" do
          book_id = book_to_delete.id
          delete "/api/v1/books/#{book_id}"
          expect { Book.find(book_id) }.to raise_error(ActiveRecord::RecordNotFound)
        end
      end

      context "when deleting multiple books" do
        let!(:book1) do
          Book.create!(
            title: "Book 1",
            author: "Author 1",
            isbn: "9780444444444",
            total_copies: 2
          )
        end

        let!(:book2) do
          Book.create!(
            title: "Book 2",
            author: "Author 2",
            isbn: "9780555555555",
            total_copies: 2
          )
        end

        it "deletes only the specified book" do
          delete "/api/v1/books/#{book1.id}"

          expect(Book.find_by(id: book1.id)).to be_nil
          expect(Book.find_by(id: book2.id)).not_to be_nil
        end

        it "can delete books sequentially" do
          expect {
            delete "/api/v1/books/#{book1.id}"
            delete "/api/v1/books/#{book2.id}"
          }.to change(Book, :count).by(-2)
        end
      end

      context "when book does not exist" do
        before do
          delete "/api/v1/books/99999"
        end

        it "returns not found status" do
          expect(response).to have_http_status(:not_found)
        end

        it "does not change book count" do
          initial_count = Book.count
          begin
            delete "/api/v1/books/99998"
          rescue ActiveRecord::RecordNotFound
            # Expected to raise, we just want to verify count doesn't change
          end
          expect(Book.count).to eq(initial_count)
        end
      end

      context "when trying to delete the same book twice" do
        it "returns not found on second attempt" do
          book_id = book_to_delete.id

          # First deletion succeeds
          delete "/api/v1/books/#{book_id}"
          expect(response).to have_http_status(:ok)

          # Second deletion should fail
          delete "/api/v1/books/#{book_id}"
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end
end
