# Project Setup Guide

## Prerequisites

- Ruby (check Gemfile for required version)
- Rails
- PostgreSQL (or your database of choice)

## Getting Started

1. **Install dependencies**
   ```bash
   bundle install
   ```

2. **Set up environment variables**
   ```bash
   cp .env.example .env.development
   ```

   Edit `.env.development` and add your actual values:
   ```
   API_URL=your_api_url_here
   API_CLIENT_ID=your_client_id_here
   API_CLIENT_SECRET=your_client_secret_here
   APP_URL=http://localhost:5173
   ```

3. **Set up the database**
   ```bash
   rails db:create
   rails db:migrate
   ```

4. **Start the application**
   ```bash
   rails server
   ```

5. **Access the application**
   - Open http://localhost:3000 in your browser

## Development

- The app runs on port 3000 by default
- Environment variables are loaded from `.env.development`
- Make sure your frontend app is running on port 5173 (as configured in APP_URL)
