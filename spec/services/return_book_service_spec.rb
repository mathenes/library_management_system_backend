require 'rails_helper'

RSpec.describe ReturnBookService do
  let(:user) { User.create!(email: "user@example.com", password: "password123", password_confirmation: "password123", role: "member") }
  let(:book) { Book.create!(title: "Test Book", author: "Test Author", isbn: "1234567890123", total_copies: 5) }

  describe '#call' do
    context 'with a valid borrowing' do
      let!(:borrowing) do
        book.update!(total_copies: 5)
        Borrowing.create!(user: user, book: book)
      end

      it 'marks the borrowing as returned' do
        expect {
          ReturnBookService.new(borrowing).call
        }.to change { borrowing.reload.returned_at }.from(nil)
      end

      it 'increments the book total_copies' do
        initial_copies = book.reload.total_copies

        ReturnBookService.new(borrowing).call

        expect(book.reload.total_copies).to eq(initial_copies + 1)
      end

      it 'returns the borrowing object' do
        result = ReturnBookService.new(borrowing).call

        expect(result).to eq(borrowing)
      end

      it 'uses a transaction for atomicity' do
        allow(borrowing).to receive(:update!).and_raise(ActiveRecord::RecordInvalid.new(borrowing))

        expect {
          ReturnBookService.new(borrowing).call
        }.to raise_error(ActiveRecord::RecordInvalid)

        # Book copies should not change if transaction fails
        expect(book.reload.total_copies).to eq(4) # Still decremented from borrowing creation
      end
    end

    context 'when borrowing is already returned' do
      let!(:borrowing) do
        book.update!(total_copies: 5)
        Borrowing.create!(user: user, book: book, returned_at: 1.day.ago)
      end

      it 'raises BookAlreadyReturned error' do
        expect {
          ReturnBookService.new(borrowing).call
        }.to raise_error(ReturnBookService::BookAlreadyReturned)
      end

      it 'does not change book total_copies' do
        initial_copies = book.reload.total_copies

        begin
          ReturnBookService.new(borrowing).call
        rescue ReturnBookService::BookAlreadyReturned
          # Expected error
        end

        expect(book.reload.total_copies).to eq(initial_copies)
      end
    end

    context 'concurrent operations' do
      let!(:borrowing) do
        book.update!(total_copies: 5)
        Borrowing.create!(user: user, book: book)
      end

      it 'handles concurrent increments safely' do
        initial_copies = book.reload.total_copies

        threads = 5.times.map do
          Thread.new do
            begin
              book.reload.increment!(:total_copies)
            rescue StandardError
              # Ignore errors
            end
          end
        end

        threads.each(&:join)

        expect(book.reload.total_copies).to eq(initial_copies + 5)
      end
    end
  end
end
