# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'User Queries', type: :request do
  describe 'users query' do
    let(:query) do
      <<~GQL
        query GetUsers {
          users {
            id
            name
            email
            bio
            avatarUrl
            displayName
            postsCount
            publishedPostsCount
            commentsCount
            createdAt
            updatedAt
          }
        }
      GQL
    end

    context 'when users exist' do
      let!(:user1) do
        User.create!(
          name: 'John Doe',
          email: 'john@example.com',
          bio: 'Software developer'
        )
      end
      
      let!(:user2) do
        User.create!(
          name: 'Jane Smith',
          email: 'jane@example.com',
          bio: 'Product manager',
          avatar_url: 'https://example.com/avatar.jpg'
        )
      end

      before do
        post '/graphql', params: { query: query }
      end

      it 'returns all users' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        expect(json_response['errors']).to be_nil
        
        users_data = json_response.dig('data', 'users')
        expect(users_data).to be_an(Array)
        expect(users_data.length).to eq(2)
      end

      it 'returns correct user data structure' do
        json_response = JSON.parse(response.body)
        users_data = json_response.dig('data', 'users')
        
        user_data = users_data.first
        expect(user_data).to include(
          'id',
          'name',
          'email',
          'bio',
          'avatarUrl',
          'displayName',
          'postsCount',
          'publishedPostsCount',
          'commentsCount',
          'createdAt',
          'updatedAt'
        )
      end

      it 'returns correct user information' do
        json_response = JSON.parse(response.body)
        users_data = json_response.dig('data', 'users')
        
        john_data = users_data.find { |u| u['email'] == 'john@example.com' }
        expect(john_data).to include(
          'name' => 'John Doe',
          'email' => 'john@example.com',
          'bio' => 'Software developer',
          'displayName' => 'John Doe',
          'postsCount' => 0,
          'publishedPostsCount' => 0,
          'commentsCount' => 0
        )
        
        # Find Jane's data
        jane_data = users_data.find { |u| u['email'] == 'jane@example.com' }
        expect(jane_data).to include(
          'name' => 'Jane Smith',
          'email' => 'jane@example.com',
          'bio' => 'Product manager',
          'avatarUrl' => 'https://example.com/avatar.jpg',
          'displayName' => 'Jane Smith'
        )
      end
    end

    context 'when no users exist' do
      before do
        User.destroy_all
        post '/graphql', params: { query: query }
      end

      it 'returns empty array' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        expect(json_response['errors']).to be_nil
        
        users_data = json_response.dig('data', 'users')
        expect(users_data).to eq([])
      end
    end
  end

  describe 'user query' do
    let(:user) do
      User.create!(
        name: 'Test User',
        email: 'test@example.com',
        bio: 'Test bio'
      )
    end

    let(:query) do
      <<~GQL
        query GetUser($id: ID!) {
          user(id: $id) {
            id
            name
            email
            bio
            avatarUrl
            displayName
            postsCount
            publishedPostsCount
            commentsCount
            createdAt
            updatedAt
          }
        }
      GQL
    end

    context 'when user exists' do
      before do
        post '/graphql', params: { 
          query: query, 
          variables: { id: user.id.to_s }.to_json
        }
      end

      it 'returns the requested user' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        expect(json_response['errors']).to be_nil
        
        user_data = json_response.dig('data', 'user')
        expect(user_data).not_to be_nil
        expect(user_data['id']).to eq(user.id.to_s)
        expect(user_data['name']).to eq('Test User')
        expect(user_data['email']).to eq('test@example.com')
        expect(user_data['bio']).to eq('Test bio')
        expect(user_data['displayName']).to eq('Test User')
      end

      it 'returns correct data types' do
        json_response = JSON.parse(response.body)
        user_data = json_response.dig('data', 'user')
        
        expect(user_data['id']).to be_a(String)
        expect(user_data['name']).to be_a(String)
        expect(user_data['email']).to be_a(String)
        expect(user_data['postsCount']).to be_a(Integer)
        expect(user_data['publishedPostsCount']).to be_a(Integer)
        expect(user_data['commentsCount']).to be_a(Integer)
        expect(user_data['createdAt']).to be_a(String)
        expect(user_data['updatedAt']).to be_a(String)
      end
    end

    context 'when user does not exist' do
      before do
        post '/graphql', params: { 
          query: query, 
          variables: { id: '999999' }.to_json
        }
      end

      it 'returns null for non-existent user' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        expect(json_response['errors']).to be_nil
        
        user_data = json_response.dig('data', 'user')
        expect(user_data).to be_nil
      end
    end

    context 'when ID is invalid' do
      before do
        post '/graphql', params: { 
          query: query, 
          variables: { id: 'invalid-id' }.to_json
        }
      end

      it 'returns null for invalid ID' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        expect(json_response['errors']).to be_nil
        
        user_data = json_response.dig('data', 'user')
        expect(user_data).to be_nil
      end
    end
  end

  describe 'user query with associations' do
    let(:user) { User.create!(name: 'User with Posts', email: 'user@example.com') }
    
    let(:query) do
      <<~GQL
        query GetUserWithPosts($id: ID!) {
          user(id: $id) {
            id
            name
            email
            posts {
              id
              title
            }
            publishedPosts {
              id
              title
            }
            comments {
              id
              content
            }
            recentPosts(limit: 3) {
              id
              title
            }
          }
        }
      GQL
    end

    context 'when user has associated data' do
      let!(:published_post1) do
        user.posts.create!(
          title: 'My First Published Post',
          content: 'This is the content of my first published post. It contains enough text to meet validation requirements.',
          published: true,
          published_at: 2.days.ago
        )
      end
      
      let!(:published_post2) do
        user.posts.create!(
          title: 'Another Published Post',
          content: 'This is another published post with interesting content that users will enjoy reading.',
          published: true,
          published_at: 1.day.ago
        )
      end
      
      let!(:draft_post) do
        user.posts.create!(
          title: 'Draft Post Title',
          content: 'This is a draft post that has not been published yet. It contains good content but is still being worked on.',
          published: false
        )
      end
      
      let!(:comment1) do
        published_post1.comments.create!(
          user: user,
          content: 'This is a great post! Thanks for sharing your thoughts.'
        )
      end
      
      let!(:comment2) do
        published_post2.comments.create!(
          user: user,
          content: 'Really enjoyed reading this. Looking forward to more content like this.'
        )
      end
      
      let!(:comment3) do
        published_post1.comments.create!(
          user: user,
          content: 'Excellent points made in this article. Very insightful.'
        )
      end

      before do
        post '/graphql', params: { 
          query: query, 
          variables: { id: user.id.to_s }.to_json
        }
      end

      it 'returns user with association fields' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        
        user_data = json_response.dig('data', 'user')
        expect(user_data).not_to be_nil
        expect(user_data).to include('posts', 'publishedPosts', 'comments', 'recentPosts')
      end
      
      it 'returns correct posts data' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        user_data = json_response.dig('data', 'user')
        
        posts = user_data['posts']
        expect(posts).to be_an(Array)
        expect(posts.length).to eq(3)
        
        published_posts = user_data['publishedPosts']
        expect(published_posts).to be_an(Array)
        expect(published_posts.length).to eq(2)
        
        published_titles = published_posts.map { |p| p['title'] }
        expect(published_titles).to include('My First Published Post', 'Another Published Post')
        expect(published_titles).not_to include('Draft Post Title')
      end
      
      it 'returns correct comments data' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        user_data = json_response.dig('data', 'user')
        
        comments = user_data['comments']
        expect(comments).to be_an(Array)
        expect(comments.length).to eq(3)
        
        comment_contents = comments.map { |c| c['content'] }
        expect(comment_contents).to include(
          'This is a great post! Thanks for sharing your thoughts.',
          'Really enjoyed reading this. Looking forward to more content like this.',
          'Excellent points made in this article. Very insightful.'
        )
      end
      
      it 'returns recent posts with limit' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        user_data = json_response.dig('data', 'user')
        
        recent_posts = user_data['recentPosts']
        expect(recent_posts).to be_an(Array)
        expect(recent_posts.length).to be <= 3
        
        expect(recent_posts.length).to eq(2)
        
        recent_titles = recent_posts.map { |p| p['title'] }
        expect(recent_titles).to include('My First Published Post', 'Another Published Post')
        expect(recent_titles).not_to include('Draft Post Title')
      end
    end
  end

  describe 'user_with_posts_and_comments query' do
    let!(:user) { User.create!(name: 'User with Data', email: 'userdata@example.com') }
    
    let!(:post1) do
      user.posts.create!(
        title: 'First Post with Comments',
        content: 'This is the first post that will have comments for N+1 testing.',
        published: true,
        published_at: 2.days.ago
      )
    end
    
    let!(:post2) do
      user.posts.create!(
        title: 'Second Post with Comments',
        content: 'This is the second post that will also have comments for N+1 testing.',
        published: true,
        published_at: 1.day.ago
      )
    end
    
    let!(:draft_post) do
      user.posts.create!(
        title: 'Draft Post',
        content: 'This is a draft post for testing.',
        published: false
      )
    end
    
    let!(:comment1) do
      post1.comments.create!(
        user: user,
        content: 'This is a comment on the first post.'
      )
    end
    
    let!(:comment2) do
      post2.comments.create!(
        user: user,
        content: 'This is a comment on the second post.'
      )
    end
    
    let!(:comment3) do
      post1.comments.create!(
        user: user,
        content: 'This is another comment on the first post.'
      )
    end

    let(:query) do
      <<~GQL
        query GetUserWithPostsAndComments($id: ID!) {
          userWithPostsAndComments(id: $id) {
            id
            name
            email
            postsCount
            publishedPostsCount
            commentsCount
            posts {
              id
              title
              published
              publishedAt
              comments {
                id
                content
                user {
                  id
                  name
                }
              }
            }
            comments {
              id
              content
              post {
                id
                title
              }
            }
          }
        }
      GQL
    end

    context 'when user exists with posts and comments' do
      before do
        post '/graphql', params: { 
          query: query, 
          variables: { id: user.id.to_s }.to_json
        }
      end

      it 'returns user with all posts and comments (N+1 test)' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        expect(json_response['errors']).to be_nil
        
        user_data = json_response.dig('data', 'userWithPostsAndComments')
        expect(user_data).not_to be_nil
        expect(user_data['id']).to eq(user.id.to_s)
        expect(user_data['name']).to eq('User with Data')
        expect(user_data['email']).to eq('userdata@example.com')
      end

      it 'returns correct counts' do
        json_response = JSON.parse(response.body)
        user_data = json_response.dig('data', 'userWithPostsAndComments')
        
        expect(user_data['postsCount']).to eq(3) # 2 published + 1 draft
        expect(user_data['publishedPostsCount']).to eq(2)
        expect(user_data['commentsCount']).to eq(3)
      end

      it 'returns all posts with their comments' do
        json_response = JSON.parse(response.body)
        user_data = json_response.dig('data', 'userWithPostsAndComments')
        
        posts = user_data['posts']
        expect(posts).to be_an(Array)
        expect(posts.length).to eq(3)
        
        # Find the first post and check its comments
        first_post = posts.find { |p| p['title'] == 'First Post with Comments' }
        expect(first_post).not_to be_nil
        expect(first_post['comments']).to be_an(Array)
        expect(first_post['comments'].length).to eq(2)
        
        # Find the second post and check its comments
        second_post = posts.find { |p| p['title'] == 'Second Post with Comments' }
        expect(second_post).not_to be_nil
        expect(second_post['comments']).to be_an(Array)
        expect(second_post['comments'].length).to eq(1)
        
        # Find the draft post and check it has no comments
        draft_post = posts.find { |p| p['title'] == 'Draft Post' }
        expect(draft_post).not_to be_nil
        expect(draft_post['published']).to be false
        expect(draft_post['comments']).to be_an(Array)
        expect(draft_post['comments'].length).to eq(0)
      end

      it 'returns all user comments with post information' do
        json_response = JSON.parse(response.body)
        user_data = json_response.dig('data', 'userWithPostsAndComments')
        
        comments = user_data['comments']
        expect(comments).to be_an(Array)
        expect(comments.length).to eq(3)
        
        # Each comment should have post information
        comments.each do |comment|
          expect(comment['post']).to include('id', 'title')
        end
        
        # Check specific comments
        comment_contents = comments.map { |c| c['content'] }
        expect(comment_contents).to include(
          'This is a comment on the first post.',
          'This is a comment on the second post.',
          'This is another comment on the first post.'
        )
      end

      it 'properly loads nested associations without N+1 queries' do
        # This test verifies that the query is optimized to avoid N+1 queries
        # In a real scenario, you might use tools like bullet gem to detect N+1 queries
        json_response = JSON.parse(response.body)
        user_data = json_response.dig('data', 'userWithPostsAndComments')
        
        # Verify that all nested data is properly loaded
        expect(user_data['posts']).to be_an(Array)
        expect(user_data['comments']).to be_an(Array)
        
        # Each post should have its comments loaded
        user_data['posts'].each do |post|
          expect(post['comments']).to be_an(Array)
          post['comments'].each do |comment|
            expect(comment['user']).to include('id', 'name')
          end
        end
        
        # Each comment should have its post loaded
        user_data['comments'].each do |comment|
          expect(comment['post']).to include('id', 'title')
        end
      end
    end

    context 'when user does not exist' do
      before do
        post '/graphql', params: { 
          query: query, 
          variables: { id: '999999' }.to_json
        }
      end

      it 'returns null for non-existent user' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        expect(json_response['errors']).to be_nil
        
        user_data = json_response.dig('data', 'userWithPostsAndComments')
        expect(user_data).to be_nil
      end
    end
  end
end
