# frozen_string_literal: true

require 'rails_helper'

RSpec.describe "Api::V1::Borrowings", type: :request do
  include ActiveSupport::Testing::TimeHelpers
  let(:member_user) do
    User.create!(
      email: 'member@example.com',
      password: 'password123',
      password_confirmation: 'password123',
      role: :member
    )
  end

  let(:librarian) do
    User.create!(
      email: 'librarian@example.com',
      password: 'password123',
      password_confirmation: 'password123',
      role: :librarian
    )
  end

  let!(:available_book) do
    Book.create!(
      title: 'Available Book',
      author: 'Test Author',
      isbn: '9780123456789',
      total_copies: 5
    )
  end

  let!(:unavailable_book) do
    Book.create!(
      title: 'Unavailable Book',
      author: 'Test Author',
      isbn: '9780987654321',
      total_copies: 0
    )
  end

  def authenticate_librarian
    post '/api/v1/sign_in', params: {
      email: librarian.email,
      password: 'password123'
    }
  end

  def authenticate_member
    post '/api/v1/sign_in', params: {
      email: member_user.email,
      password: 'password123'
    }
  end

  describe "POST /api/v1/borrowings" do
    let(:valid_borrowing_params) do
      {
        borrowing: {
          book_id: available_book.id,
          user_id: member_user.id
        }
      }
    end

    include_examples "librarian only endpoint", :post, "/api/v1/borrowings", -> { valid_borrowing_params }

    context "when authenticated as librarian" do
      before do
        librarian
        authenticate_librarian
      end

      context "with valid parameters" do
        it "creates a new borrowing" do
          expect {
            post '/api/v1/borrowings', params: valid_borrowing_params
          }.to change(Borrowing, :count).by(1)
        end

        it "returns http success" do
          post '/api/v1/borrowings', params: valid_borrowing_params
          expect(response).to have_http_status(:success)
        end

        it "returns the created borrowing" do
          post '/api/v1/borrowings', params: valid_borrowing_params
          expect(json_data).to have_key('id')
          expect(json_data).to have_key('type')
          expect(json_data).to have_key('attributes')
          expect(json_attributes).to have_key('user_id')
          expect(json_attributes).to have_key('book_id')
          expect(json_attributes).to have_key('due_date')
        end

        it "sets the correct user_id" do
          post '/api/v1/borrowings', params: valid_borrowing_params
          expect(json_attributes['user_id']).to eq(member_user.id)
        end

        it "sets the correct book_id" do
          post '/api/v1/borrowings', params: valid_borrowing_params
          expect(json_attributes['book_id']).to eq(available_book.id)
        end

        it "sets a due_date" do
          post '/api/v1/borrowings', params: valid_borrowing_params
          expect(json_attributes['due_date']).to be_present
        end

        it "sets due_date to 14 days from now" do
          travel_to Time.current do
            post '/api/v1/borrowings', params: valid_borrowing_params
            due_date = Time.parse(json_attributes['due_date'])
            expected_due_date = Time.current + 14.days
            expect(due_date).to be_within(1.second).of(expected_due_date)
          end
        end

        it "decrements the book's total_copies" do
          expect {
            post '/api/v1/borrowings', params: valid_borrowing_params
          }.to change { available_book.reload.total_copies }.from(5).to(4)
        end

        it "persists the borrowing to the database" do
          post '/api/v1/borrowings', params: valid_borrowing_params
          borrowing = Borrowing.last
          expect(borrowing.user_id).to eq(member_user.id)
          expect(borrowing.book_id).to eq(available_book.id)
          expect(borrowing.due_date).to be_present
        end

        it "has returned_at as nil" do
          post '/api/v1/borrowings', params: valid_borrowing_params
          expect(json_attributes['returned_at']).to be_nil
        end

        it "returns correct type" do
          post '/api/v1/borrowings', params: valid_borrowing_params
          expect(json_type).to eq('borrowing')
        end

        it "includes relationships" do
          post '/api/v1/borrowings', params: valid_borrowing_params
          expect(json_data['relationships']).to have_key('book')
          expect(json_data['relationships']).to have_key('user')
        end
      end

      context "with unavailable book" do
        let(:unavailable_borrowing_params) do
          {
            borrowing: {
              book_id: unavailable_book.id,
              user_id: member_user.id
            }
          }
        end

        before do
          post '/api/v1/borrowings', params: unavailable_borrowing_params
        end

        it "does not create a borrowing" do
          initial_count = Borrowing.count
          post '/api/v1/borrowings', params: unavailable_borrowing_params
          expect(Borrowing.count).to eq(initial_count)
        end

        it "returns unprocessable entity status" do
          expect(response).to have_http_status(:unprocessable_content)
        end

        it "returns validation errors" do
          expect(json_response['errors']).to include('Book is not available for borrowing (no copies available)')
        end

        it "does not change the book's total_copies" do
          expect {
            post '/api/v1/borrowings', params: unavailable_borrowing_params
          }.not_to change { unavailable_book.reload.total_copies }
        end
      end

      context "with invalid parameters" do
        context "when book_id is missing" do
          before do
            post '/api/v1/borrowings', params: {
              borrowing: { user_id: member_user.id }
            }
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to be_present
          end

          it "does not create a borrowing" do
            initial_count = Borrowing.count
            post '/api/v1/borrowings', params: {
              borrowing: { user_id: member_user.id }
            }
            expect(Borrowing.count).to eq(initial_count)
          end
        end

        context "when user_id is missing" do
          before do
            post '/api/v1/borrowings', params: {
              borrowing: { book_id: available_book.id }
            }
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to be_present
          end
        end

        context "when book_id does not exist" do
          before do
            post '/api/v1/borrowings', params: {
              borrowing: {
                book_id: 99999,
                user_id: member_user.id
              }
            }
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to be_present
          end
        end

        context "when user_id does not exist" do
          before do
            post '/api/v1/borrowings', params: {
              borrowing: {
                book_id: available_book.id,
                user_id: 99999
              }
            }
          end

          it "returns unprocessable entity status" do
            expect(response).to have_http_status(:unprocessable_content)
          end

          it "returns validation errors" do
            expect(json_response['errors']).to be_present
          end
        end
      end

      context "with multiple borrowings" do
        let(:another_user) do
          User.create!(
            email: 'another_user@example.com',
            password: 'password123',
            password_confirmation: 'password123',
            role: :member
          )
        end

        it "allows multiple users to borrow the same book" do
          post '/api/v1/borrowings', params: valid_borrowing_params
          expect(response).to have_http_status(:success)

          post '/api/v1/borrowings', params: {
            borrowing: {
              book_id: available_book.id,
              user_id: another_user.id
            }
          }
          expect(response).to have_http_status(:success)
          expect(available_book.reload.total_copies).to eq(3)
        end

        it "allows same user to borrow different books" do
          another_book = Book.create!(
            title: 'Another Book',
            author: 'Another Author',
            isbn: '9781111111111',
            total_copies: 3
          )

          post '/api/v1/borrowings', params: valid_borrowing_params
          expect(response).to have_http_status(:success)

          post '/api/v1/borrowings', params: {
            borrowing: {
              book_id: another_book.id,
              user_id: member_user.id
            }
          }
          expect(response).to have_http_status(:success)
          expect(member_user.borrowings.count).to eq(2)
        end

        it "decrements correctly for each borrowing" do
          initial_copies = available_book.total_copies

          3.times do |i|
            user = User.create!(
              email: "user#{i}@example.com",
              password: 'password123',
              password_confirmation: 'password123',
              role: :member
            )
            post '/api/v1/borrowings', params: {
              borrowing: {
                book_id: available_book.id,
                user_id: user.id
              }
            }
            expect(response).to have_http_status(:success)
          end

          expect(available_book.reload.total_copies).to eq(initial_copies - 3)
        end
      end

      context "when borrowing the last copy" do
        let(:last_copy_book) do
          Book.create!(
            title: 'Last Copy Book',
            author: 'Test Author',
            isbn: '9782222222222',
            total_copies: 1
          )
        end

        it "succeeds for the first borrowing" do
          post '/api/v1/borrowings', params: {
            borrowing: {
              book_id: last_copy_book.id,
              user_id: member_user.id
            }
          }
          expect(response).to have_http_status(:success)
          expect(last_copy_book.reload.total_copies).to eq(0)
        end

        it "fails for subsequent borrowing" do
          # First borrowing
          post '/api/v1/borrowings', params: {
            borrowing: {
              book_id: last_copy_book.id,
              user_id: member_user.id
            }
          }

          # Second borrowing should fail
          another_user = User.create!(
            email: 'another@example.com',
            password: 'password123',
            password_confirmation: 'password123',
            role: :member
          )

          post '/api/v1/borrowings', params: {
            borrowing: {
              book_id: last_copy_book.id,
              user_id: another_user.id
            }
          }

          expect(response).to have_http_status(:unprocessable_content)
          expect(json_response['errors']).to include('Book is not available for borrowing (no copies available)')
          expect(last_copy_book.reload.total_copies).to eq(0)
        end
      end

      context "edge cases" do
        it "handles empty borrowing params" do
          post '/api/v1/borrowings', params: { borrowing: {} }
          expect(response).to have_http_status(:bad_request)
        end

        it "ignores extra parameters" do
          post '/api/v1/borrowings', params: {
            borrowing: {
              book_id: available_book.id,
              user_id: member_user.id,
              returned_at: Time.current,
              due_date: 30.days.from_now
            }
          }

          # Should succeed (extra params are ignored by permit)
          expect(response).to have_http_status(:success)

          # But due_date should be set by the model, not from params
          borrowing = Borrowing.last
          expect(borrowing.due_date).to be_within(1.second).of(Time.current + 14.days)
          expect(borrowing.returned_at).to be_nil
        end
      end
    end

    context "when authenticated as member (non-librarian)" do
      before do
        member_user
        authenticate_member
      end

      it "returns forbidden status" do
        post '/api/v1/borrowings', params: valid_borrowing_params
        expect(response).to have_http_status(:forbidden)
      end

      it "does not create a borrowing" do
        expect {
          post '/api/v1/borrowings', params: valid_borrowing_params
        }.not_to change(Borrowing, :count)
      end

      it "does not change book total_copies" do
        expect {
          post '/api/v1/borrowings', params: valid_borrowing_params
        }.not_to change { available_book.reload.total_copies }
      end
    end
  end
end
