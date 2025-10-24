# frozen_string_literal: true

require "rails_helper"

RSpec.describe Api::V1::BookSerializer, type: :serializer do
  let(:book) do
    Book.create!(
      title: "The Great Gatsby",
      author: "F. Scott Fitzgerald",
      genre: "Fiction",
      isbn: "9780743273565",
      total_copies: 5
    )
  end

  let(:serializer) { described_class.new(book) }
  let(:serialized_data) { serializer.serializable_hash[:data] }
  let(:attributes) { serialized_data[:attributes] }

  describe "serialization" do
    it "includes the correct type" do
      expect(serialized_data[:type]).to eq(:book)
    end

    it "includes the id" do
      expect(serialized_data[:id]).to eq(book.id.to_s)
    end

    describe "attributes" do
      it "includes id" do
        expect(attributes[:id]).to eq(book.id)
      end

      it "includes title" do
        expect(attributes[:title]).to eq("The Great Gatsby")
      end

      it "includes author" do
        expect(attributes[:author]).to eq("F. Scott Fitzgerald")
      end

      it "includes genre" do
        expect(attributes[:genre]).to eq("Fiction")
      end

      it "includes isbn" do
        expect(attributes[:isbn]).to eq("9780743273565")
      end

      it "includes total_copies" do
        expect(attributes[:total_copies]).to eq(5)
      end

      it "includes created_at in ISO8601 format" do
        expect(attributes[:created_at]).to eq(book.created_at.iso8601)
        expect(attributes[:created_at]).to match(/\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z/)
      end

      it "includes updated_at in ISO8601 format" do
        expect(attributes[:updated_at]).to eq(book.updated_at.iso8601)
        expect(attributes[:updated_at]).to match(/\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z/)
      end
    end

    describe "with multiple books" do
      let(:books) do
        [
          Book.create!(title: "1984", author: "George Orwell", genre: "Science Fiction", isbn: "9780451524935", total_copies: 6),
          Book.create!(title: "Pride and Prejudice", author: "Jane Austen", genre: "Romance", isbn: "9780141439518", total_copies: 3)
        ]
      end

      let(:serializer) { described_class.new(books) }
      let(:serialized_data) { serializer.serializable_hash[:data] }

      it "serializes multiple books" do
        expect(serialized_data).to be_an(Array)
        expect(serialized_data.length).to eq(2)
      end

      it "includes correct attributes for each book" do
        first_book_attrs = serialized_data.first[:attributes]
        expect(first_book_attrs[:title]).to eq("1984")
        expect(first_book_attrs[:author]).to eq("George Orwell")

        second_book_attrs = serialized_data.second[:attributes]
        expect(second_book_attrs[:title]).to eq("Pride and Prejudice")
        expect(second_book_attrs[:author]).to eq("Jane Austen")
      end
    end

    describe "with nil genre" do
      let(:book) do
        Book.create!(
          title: "Unknown Genre Book",
          author: "Test Author",
          isbn: "9781234567890",
          total_copies: 1,
          genre: nil
        )
      end

      it "handles nil genre gracefully" do
        expect(attributes[:genre]).to be_nil
      end
    end
  end
end
