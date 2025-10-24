require 'rails_helper'

RSpec.describe "Api::V1::Returns", type: :request do
  let(:librarian) { User.create!(email: "librarian@example.com", password: "password123", password_confirmation: "password123", role: "librarian") }
  let(:member) { User.create!(email: "member@example.com", password: "password123", password_confirmation: "password123", role: "member") }
  let(:book) { Book.create!(title: "Test Book", author: "Test Author", isbn: "1234567890123", total_copies: 5) }

  def authenticate_librarian
    post "/api/v1/sign_in", params: {
      email: librarian.email,
      password: "password123"
    }
  end

  def authenticate_member
    post "/api/v1/sign_in", params: {
      email: member.email,
      password: "password123"
    }
  end

  describe "PATCH /api/v1/borrowings/:borrowing_id/return" do
    context "when user is a librarian" do
      before do
        librarian
        authenticate_librarian
      end

      context "with a valid borrowing" do
        let!(:borrowing) do
          book.update!(total_copies: 5)
          Borrowing.create!(user: member, book: book)
        end

        it "marks the borrowing as returned" do
          expect {
            patch "/api/v1/borrowings/#{borrowing.id}/return"
          }.to change { borrowing.reload.returned_at }.from(nil)

          expect(response).to have_http_status(:ok)
        end

        it "increments the book's total_copies" do
          initial_copies = book.reload.total_copies

          patch "/api/v1/borrowings/#{borrowing.id}/return"

          expect(book.reload.total_copies).to eq(initial_copies + 1)
        end

        it "returns success message with borrowing details" do
          patch "/api/v1/borrowings/#{borrowing.id}/return"

          json_response = JSON.parse(response.body)
          expect(json_response["message"]).to eq("Book returned successfully")
          expect(json_response["borrowing"]["id"]).to eq(borrowing.id)
          expect(json_response["borrowing"]["returned_at"]).not_to be_nil
        end

        it "handles concurrent increments safely with database-level atomicity" do
          # This test demonstrates that increment! is atomic and safe for concurrent operations
          initial_copies = book.reload.total_copies

          threads = 5.times.map do
            Thread.new do
              # Each thread tries to increment the book copies
              # All should succeed thanks to database-level atomicity
              begin
                book.reload.increment!(:total_copies)
              rescue StandardError
                # Ignore errors for this test
              end
            end
          end

          threads.each(&:join)

          # The book copies should be incremented correctly (atomically)
          expect(book.reload.total_copies).to eq(initial_copies + 5)
        end
      end

      context "when borrowing is already returned" do
        let!(:borrowing) do
          book.update!(total_copies: 5)
          Borrowing.create!(user: member, book: book, returned_at: 1.day.ago)
        end

        it "returns an error" do
          initial_copies = book.reload.total_copies

          patch "/api/v1/borrowings/#{borrowing.id}/return"

          expect(response).to have_http_status(:unprocessable_content)
          json_response = JSON.parse(response.body)
          expect(json_response["error"]).to eq("This book has already been returned")

          # Book copies should not change
          expect(book.reload.total_copies).to eq(initial_copies)
        end
      end

      context "when borrowing does not exist" do
        it "returns not found error" do
          patch "/api/v1/borrowings/99999/return"

          expect(response).to have_http_status(:not_found)
          json_response = JSON.parse(response.body)
          expect(json_response["error"]).to eq("Borrowing not found")
        end
      end
    end

    context "when user is a member" do
      before do
        member
        authenticate_member
      end

      let!(:borrowing) do
        book.update!(total_copies: 5)
        Borrowing.create!(user: member, book: book)
      end

      it "returns forbidden" do
        patch "/api/v1/borrowings/#{borrowing.id}/return"

        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when user is not authenticated" do
      let!(:borrowing) do
        book.update!(total_copies: 5)
        Borrowing.create!(user: member, book: book)
      end

      it "returns unauthorized" do
        patch "/api/v1/borrowings/#{borrowing.id}/return"

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
