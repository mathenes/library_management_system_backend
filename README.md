# Library Management System Backend

A RESTful API backend for a library management system built with Ruby on Rails 8.1. This application provides endpoints for managing books, user borrowings, and authentication.

## Features

- 📚 Book management (CRUD operations)
- 👥 User authentication and authorization with Devise
- 📖 Book borrowing and return system
- 🔒 API token-based authentication
- 📊 Pagination support with Kaminari
- 🧪 Comprehensive test coverage with RSpec

## Prerequisites

Before you begin, ensure you have the following installed on your system:

- **Ruby**: 3.3.9
- **Rails**: 8.1.0
- **PostgreSQL**: 9.3 or higher
- **Bundler**: Latest version

### Installing Ruby

It's recommended to use a Ruby version manager like [rbenv](https://github.com/rbenv/rbenv) or [asdf](https://asdf-vm.com/):

**Using rbenv:**
```bash
rbenv install 3.3.9
rbenv global 3.3.9
```

**Using asdf:**
```bash
asdf install ruby 3.3.9
asdf global ruby 3.3.9
```

### Installing PostgreSQL

**On macOS with Homebrew:**
```bash
brew install postgresql@15
brew services start postgresql@15
```

**On Ubuntu/Debian:**
```bash
sudo apt-get update
sudo apt-get install postgresql postgresql-contrib libpq-dev
sudo service postgresql start
```

## Setup Instructions

### 1. Clone the Repository

```bash
git clone git@github.com:mathenes/library_management_system_backend.git
cd library_management_system_backend
```

### 2. Install Dependencies

```bash
bundle install
```

### 3. Database Setup

Create and set up the database:

```bash
# Create databases
rails db:create

# Run migrations
rails db:migrate

# Seed the database with initial data (optional)
rails db:seed
```

For the test database:
```bash
rails db:test:prepare
```

### 4. Start the Server

```bash
# Start the Rails server
rails server

The API will be available at `http://localhost:3000`

## Running Tests

This project uses RSpec for testing.

### Run all tests:
```bash
bundle exec rspec
```

### Run tests with detailed output:
```bash
bundle exec rspec -fd
```

### Run specific test files:
```bash
bundle exec rspec spec/models/book_spec.rb
bundle exec rspec spec/requests/api/v1/books_spec.rb
```

### Run tests with coverage:
```bash
COVERAGE=true bundle exec rspec
```

## API Endpoints

### Authentication

| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/api/v1/sign_up` | Register a new user |
| POST | `/api/v1/sign_in` | Sign in and receive API token |
| DELETE | `/api/v1/sign_out` | Sign out |
| GET | `/api/v1/profile` | Get current user profile |

### Books

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/v1/books` | List all books (paginated) |
| POST | `/api/v1/books` | Create a new book (admin only) |
| PATCH/PUT | `/api/v1/books/:id` | Update a book (admin only) |
| DELETE | `/api/v1/books/:id` | Delete a book (admin only) |

### Borrowings

| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/api/v1/borrowings` | Borrow a book (librarian only) |
| PATCH/PUT | `/api/v1/borrowings/:id/return` | Return a borrowed book (librarian only) |

### Search

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/v1/search` | Search books by title, author, or ISBN (paginated) |

### Librarian Dashboard

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/v1/librarian/dashboard` | Get dashboard statistics and overdue books (librarian only) |

## API Endpoint Details

### Search Endpoint

**GET** `/api/v1/search`

Search for books by title, author, or ISBN. Supports pagination.

**Query Parameters:**
- `query` (required): Search term to match against book title, author, or ISBN
- `page` (optional): Page number for pagination (default: 1)
- `per_page` (optional): Number of results per page (default: 10, max: 50)

**Example Request:**
```bash
GET /api/v1/search?query=ruby&page=1&per_page=10
```

**Response:**
Returns paginated book results with metadata.

### Librarian Dashboard

**GET** `/api/v1/librarian/dashboard`

Provides dashboard statistics for librarians including book counts, overdue information, and member details.

**Authentication:** Requires librarian role

**Response:**
```json
{
  "total_books": 1250,
  "total_borrowed_books": 87,
  "books_due_today": 12,
  "members_with_overdue_books": [
    {
      "id": 123,
      "email": "user@example.com",
      "overdue_books": [
        {
          "id": 456,
          "title": "Book Title",
          "author": "Author Name",
          "due_date": "2025-10-20",
          "days_overdue": 4
        }
      ]
    }
  ]
}
```

## Development Tools

### Code Quality

Run RuboCop for style checking:
```bash
bundle exec rubocop
```

Auto-correct violations:
```bash
bundle exec rubocop -A
```

### Security Audits

Check for security vulnerabilities:
```bash
bundle exec brakeman
bundle exec bundler-audit
```

### CI Script

Run the full CI suite:
```bash
bin/ci
```

## Database Schema

### Main Tables

- **users**: User accounts with authentication
- **books**: Book catalog with availability tracking
- **borrowings**: Borrowing records with due dates and return status

## Tech Stack

- **Framework**: Ruby on Rails 8.1
- **Database**: PostgreSQL
- **Authentication**: Devise
- **Serialization**: jsonapi-serializer
- **Pagination**: Kaminari
- **Testing**: RSpec, Shoulda Matchers
- **Web Server**: Puma
- **CORS**: Rack CORS
- **Caching**: Solid Cache
- **Background Jobs**: Solid Queue
- **Deployment**: Kamal (Docker)