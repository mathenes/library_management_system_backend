require 'rails_helper'

RSpec.describe "Api::V1::Librarian::Dashboard", type: :request do
  let(:librarian) do
    User.create!(
      email: "librarian@example.com",
      password: "password123",
      password_confirmation: "password123",
      role: :librarian
    )
  end

  let(:member) do
    User.create!(
      email: "member@example.com",
      password: "password123",
      password_confirmation: "password123",
      role: :member
    )
  end

  def authenticate_librarian
    post "/api/v1/sign_in", params: {
      email: librarian.email,
      password: "password123"
    }
  end

  describe "GET /api/v1/librarian/dashboard" do
    include_examples "librarian only endpoint", :get, "/api/v1/librarian/dashboard"

    context "when authenticated as librarian" do
      before do
        librarian
        authenticate_librarian
      end

      context "with sample data" do
        let!(:book1) do
          Book.create!(
            title: "Book One",
            author: "Author One",
            genre: "Fiction",
            isbn: "9780111111111",
            total_copies: 5
          )
        end

        let!(:book2) do
          Book.create!(
            title: "Book Two",
            author: "Author Two",
            genre: "Non-Fiction",
            isbn: "9780222222222",
            total_copies: 3
          )
        end

        let!(:book3) do
          Book.create!(
            title: "Book Three",
            author: "Author Three",
            genre: "Fantasy",
            isbn: "9780333333333",
            total_copies: 2
          )
        end

        let!(:overdue_borrowing) do
          borrowing = Borrowing.create!(
            user: member,
            book: book1,
            created_at: 3.days.ago
          )
          borrowing.update_column(:due_date, 2.days.ago.to_time)
          borrowing
        end

        let!(:due_today_borrowing) do
          borrowing = Borrowing.create!(
            user: member,
            book: book2,
            created_at: 1.day.ago
          )
          borrowing.update_column(:due_date, Time.current.midday)
          borrowing
        end

        let!(:future_borrowing) do
          Borrowing.create!(
            user: member,
            book: book3,
            created_at: Time.current
          )
        end

        it "returns dashboard data successfully" do
          get "/api/v1/librarian/dashboard"

          expect(response).to have_http_status(:ok)
        end

        it "returns all required dashboard metrics" do
          get "/api/v1/librarian/dashboard"

          expect(json_response).to have_key("total_books")
          expect(json_response).to have_key("total_borrowed_books")
          expect(json_response).to have_key("books_due_today")
          expect(json_response).to have_key("members_with_overdue_books")
        end

        it "calculates total books in collection correctly" do
          get "/api/v1/librarian/dashboard"

          expect(json_response["total_books"]).to eq(10) # 5 + 3 + 2
        end

        it "calculates total borrowed books correctly" do
          get "/api/v1/librarian/dashboard"

          expect(json_response["total_borrowed_books"]).to eq(3)
        end

        it "calculates books due today correctly" do
          get "/api/v1/librarian/dashboard"

          expect(json_response["books_due_today"]).to eq(1)
        end

        it "returns members with overdue books" do
          get "/api/v1/librarian/dashboard"

          overdue_members = json_response["members_with_overdue_books"]
          expect(overdue_members).to be_an(Array)
          expect(overdue_members.length).to eq(1)

          overdue_member = overdue_members.first
          expect(overdue_member["id"]).to eq(member.id)
          expect(overdue_member["email"]).to eq(member.email)
          expect(overdue_member["overdue_books"]).to be_an(Array)
          expect(overdue_member["overdue_books"].length).to eq(1)

          overdue_book = overdue_member["overdue_books"].first
          expect(overdue_book["id"]).to eq(book1.id)
          expect(overdue_book["title"]).to eq(book1.title)
          expect(overdue_book["author"]).to eq(book1.author)
          expect(overdue_book["days_overdue"]).to eq(2)
        end

        context "when multiple members have overdue books" do
          let!(:another_member) do
            User.create!(
              email: "another_member@example.com",
              password: "password123",
              password_confirmation: "password123",
              role: :member
            )
          end

          let!(:another_book) do
            Book.create!(
              title: "Another Book",
              author: "Another Author",
              genre: "Mystery",
              isbn: "9780444444444",
              total_copies: 1
            )
          end

          let!(:another_overdue_borrowing) do
            borrowing = Borrowing.create!(
              user: another_member,
              book: another_book,
              created_at: 2.days.ago
            )
            borrowing.update_column(:due_date, 1.day.ago.to_time)
            borrowing
          end

          it "returns all members with overdue books" do
            get "/api/v1/librarian/dashboard"

            overdue_members = json_response["members_with_overdue_books"]
            expect(overdue_members.length).to eq(2)

            member_emails = overdue_members.map { |m| m["email"] }
            expect(member_emails).to include(member.email, another_member.email)
          end
        end

        context "when member has multiple overdue books" do
          let!(:another_book_for_same_member) do
            Book.create!(
              title: "Second Overdue Book",
              author: "Same Author",
              genre: "Drama",
              isbn: "9780555555555",
              total_copies: 1
            )
          end

          let!(:second_overdue_borrowing) do
            borrowing = Borrowing.create!(
              user: member,
              book: another_book_for_same_member,
              created_at: 4.days.ago
            )
            borrowing.update_column(:due_date, 3.days.ago.to_time)
            borrowing
          end

          it "groups all overdue books under the same member" do
            get "/api/v1/librarian/dashboard"

            overdue_members = json_response["members_with_overdue_books"]
            expect(overdue_members.length).to eq(1)

            overdue_member = overdue_members.first
            expect(overdue_member["email"]).to eq(member.email)
            expect(overdue_member["overdue_books"].length).to eq(2)

            book_titles = overdue_member["overdue_books"].map { |b| b["title"] }
            expect(book_titles).to include("Book One", "Second Overdue Book")
          end
        end
      end

      context "with no data" do
        it "returns zero metrics when no books exist" do
          get "/api/v1/librarian/dashboard"

          expect(json_response["total_books"]).to eq(0)
          expect(json_response["total_borrowed_books"]).to eq(0)
          expect(json_response["books_due_today"]).to eq(0)
          expect(json_response["members_with_overdue_books"]).to eq([])
        end
      end

      context "with books but no borrowings" do
        let!(:book) do
          Book.create!(
            title: "Unborrowed Book",
            author: "Available Author",
            genre: "Available",
            isbn: "9780999999999",
            total_copies: 10
          )
        end

        it "returns correct metrics" do
          get "/api/v1/librarian/dashboard"

          expect(json_response["total_books"]).to eq(10)
          expect(json_response["total_borrowed_books"]).to eq(0)
          expect(json_response["books_due_today"]).to eq(0)
          expect(json_response["members_with_overdue_books"]).to eq([])
        end
      end
    end
  end
end
