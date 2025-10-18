# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::UsersController, type: :controller do
  let!(:user) { User.create!(name: 'John Doe', email: 'john@example.com', bio: 'Test bio') }
  let!(:other_user) { User.create!(name: 'Jane Smith', email: 'jane@example.com') }
  
  let!(:published_post) do
    user.posts.create!(
      title: 'Published Post',
      content: 'This is a published post',
      published: true,
      published_at: 1.day.ago
    )
  end
  
  let!(:draft_post) do
    user.posts.create!(
      title: 'Draft Post',
      content: 'This is a draft post',
      published: false
    )
  end
  
  let!(:comment) do
    user.comments.create!(
      content: 'This is a comment',
      post: published_post
    )
  end

  describe 'GET #index' do
    it 'returns all users with success response' do
      get :index
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['success']).to be true
      expect(json_response['data']).to be_an(Array)
      expect(json_response['data'].length).to eq(2)
      
      user_data = json_response['data'].find { |u| u['id'] == user.id }
      expect(user_data['name']).to eq('John Doe')
      expect(user_data['email']).to eq('john@example.com')
      expect(user_data['bio']).to eq('Test bio')
      expect(user_data['posts_count']).to eq(2)
      expect(user_data['published_posts_count']).to eq(1)
      expect(user_data['comments_count']).to eq(1)
    end
  end

  describe 'GET #show' do
    context 'when user exists' do
      it 'returns the user with detailed information' do
        get :show, params: { id: user.id }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']['id']).to eq(user.id)
        expect(json_response['data']['name']).to eq('John Doe')
        expect(json_response['data']['email']).to eq('john@example.com')
        expect(json_response['data']['posts']).to be_an(Array)
        expect(json_response['data']['comments']).to be_an(Array)
        expect(json_response['data']['posts'].length).to eq(2)
        expect(json_response['data']['comments'].length).to eq(1)
      end
    end

    context 'when user does not exist' do
      it 'returns not found error' do
        get :show, params: { id: 999999 }
        
        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Record not found')
      end
    end
  end

  describe 'POST #create' do
    context 'with valid parameters' do
      let(:valid_params) do
        {
          user: {
            name: 'New User',
            email: 'newuser@example.com',
            bio: 'New user bio',
            avatar_url: 'https://example.com/avatar.jpg'
          }
        }
      end

      it 'creates a new user and returns success response' do
        expect {
          post :create, params: valid_params
        }.to change(User, :count).by(1)
        
        expect(response).to have_http_status(:created)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']['name']).to eq('New User')
        expect(json_response['data']['email']).to eq('newuser@example.com')
        expect(json_response['data']['bio']).to eq('New user bio')
        expect(json_response['data']['avatar_url']).to eq('https://example.com/avatar.jpg')
      end
    end

    context 'with invalid parameters' do
      let(:invalid_params) do
        {
          user: {
            name: '',
            email: 'invalid-email'
          }
        }
      end

      it 'does not create a user and returns validation errors' do
        expect {
          post :create, params: invalid_params
        }.not_to change(User, :count)
        
        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Validation failed')
        expect(json_response['errors']).to be_an(Array)
        expect(json_response['errors']).to include(match(/Name can't be blank/))
        expect(json_response['errors']).to include(match(/Email is invalid/))
      end
    end

    context 'with duplicate email' do
      let(:duplicate_email_params) do
        {
          user: {
            name: 'Another User',
            email: user.email
          }
        }
      end

      it 'does not create a user and returns validation error' do
        expect {
          post :create, params: duplicate_email_params
        }.not_to change(User, :count)
        
        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['errors']).to include(match(/Email has already been taken/))
      end
    end
  end

  describe 'PATCH #update' do
    context 'with valid parameters' do
      let(:update_params) do
        {
          id: user.id,
          user: {
            name: 'Updated Name',
            bio: 'Updated bio'
          }
        }
      end

      it 'updates the user and returns success response' do
        patch :update, params: update_params
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']['name']).to eq('Updated Name')
        expect(json_response['data']['bio']).to eq('Updated bio')
        
        user.reload
        expect(user.name).to eq('Updated Name')
        expect(user.bio).to eq('Updated bio')
      end
    end

    context 'with invalid parameters' do
      let(:invalid_update_params) do
        {
          id: user.id,
          user: {
            name: '',
            email: 'invalid-email'
          }
        }
      end

      it 'does not update the user and returns validation errors' do
        original_name = user.name
        patch :update, params: invalid_update_params
        
        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Validation failed')
        
        user.reload
        expect(user.name).to eq(original_name)
      end
    end

    context 'when user does not exist' do
      it 'returns not found error' do
        patch :update, params: { id: 999999, user: { name: 'New Name' } }
        
        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Record not found')
      end
    end
  end

  describe 'DELETE #destroy' do
    context 'when user exists' do
      it 'deletes the user and returns success message' do
        expect {
          delete :destroy, params: { id: user.id }
        }.to change(User, :count).by(-1)
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']['message']).to eq('User deleted successfully')
      end
    end

    context 'when user does not exist' do
      it 'returns not found error' do
        delete :destroy, params: { id: 999999 }
        
        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Record not found')
      end
    end
  end

  describe 'GET #posts' do
    context 'when user exists' do
      it 'returns all posts for the user' do
        get :posts, params: { id: user.id }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']).to be_an(Array)
        expect(json_response['data'].length).to eq(2)
        
        post_titles = json_response['data'].map { |p| p['title'] }
        expect(post_titles).to include('Published Post', 'Draft Post')
      end

      it 'filters published posts only when published_only=true' do
        get :posts, params: { id: user.id, published_only: 'true' }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['data'].length).to eq(1)
        expect(json_response['data'].first['title']).to eq('Published Post')
        expect(json_response['data'].first['published']).to be true
      end

      it 'limits posts when limit parameter is provided' do
        get :posts, params: { id: user.id, limit: 1 }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['data'].length).to eq(1)
      end
    end

    context 'when user does not exist' do
      it 'returns not found error' do
        get :posts, params: { id: 999999 }
        
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'GET #comments' do
    context 'when user exists' do
      it 'returns all comments for the user' do
        get :comments, params: { id: user.id }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']).to be_an(Array)
        expect(json_response['data'].length).to eq(1)
        expect(json_response['data'].first['content']).to eq('This is a comment')
      end

      it 'limits comments when limit parameter is provided' do
        # Create additional comment
        user.comments.create!(content: 'Another comment', post: published_post)
        
        get :comments, params: { id: user.id, limit: 1 }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['data'].length).to eq(1)
      end
    end

    context 'when user does not exist' do
      it 'returns not found error' do
        get :comments, params: { id: 999999 }
        
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'GET #published_posts' do
    context 'when user exists' do
      it 'returns only published posts for the user' do
        get :published_posts, params: { id: user.id }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']).to be_an(Array)
        expect(json_response['data'].length).to eq(1)
        expect(json_response['data'].first['title']).to eq('Published Post')
        expect(json_response['data'].first['published']).to be true
      end

      it 'limits published posts when limit parameter is provided' do
        # Create another published post
        user.posts.create!(
          title: 'Another Published Post',
          content: 'Another published post content',
          published: true,
          published_at: 2.days.ago
        )
        
        get :published_posts, params: { id: user.id, limit: 1 }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['data'].length).to eq(1)
      end
    end

    context 'when user does not exist' do
      it 'returns not found error' do
        get :published_posts, params: { id: 999999 }
        
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'GET #recent_posts' do
    context 'when user exists' do
      it 'returns recent posts for the user with default limit' do
        get :recent_posts, params: { id: user.id }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']).to be_an(Array)
        expect(json_response['data'].length).to eq(1) # Only published posts are returned
        expect(json_response['data'].first['title']).to eq('Published Post')
      end

      it 'respects custom limit parameter' do
        get :recent_posts, params: { id: user.id, limit: 10 }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['data'].length).to eq(1)
      end
    end

    context 'when user does not exist' do
      it 'returns not found error' do
        get :recent_posts, params: { id: 999999 }
        
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'GET #with_posts_and_comments' do
    context 'when user exists' do
      it 'returns user with all posts and comments' do
        get :with_posts_and_comments, params: { id: user.id }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']['id']).to eq(user.id)
        expect(json_response['data']['posts']).to be_an(Array)
        expect(json_response['data']['comments']).to be_an(Array)
        expect(json_response['data']['posts'].length).to eq(2)
        expect(json_response['data']['comments'].length).to eq(1)
        
        # Check that posts include comments
        post_with_comments = json_response['data']['posts'].find { |p| p['id'] == published_post.id }
        expect(post_with_comments['comments']).to be_an(Array)
        expect(post_with_comments['comments'].length).to eq(1)
        
        # Check that comments include post information
        comment_with_post = json_response['data']['comments'].first
        expect(comment_with_post['post']).to be_present
        expect(comment_with_post['post']['id']).to eq(published_post.id)
      end
    end

    context 'when user does not exist' do
      it 'returns not found error' do
        get :with_posts_and_comments, params: { id: 999999 }
        
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'parameter handling' do
    context 'when required user parameter is missing in create' do
      it 'returns bad request error' do
        post :create, params: {}
        
        expect(response).to have_http_status(:bad_request)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to include('param is missing or the value is empty or invalid: user')
      end
    end

    context 'when required user parameter is missing in update' do
      it 'returns bad request error' do
        patch :update, params: { id: user.id }
        
        expect(response).to have_http_status(:bad_request)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to include('param is missing or the value is empty or invalid: user')
      end
    end
  end

  describe 'response format' do
    it 'always returns JSON format' do
      get :index
      expect(response.content_type).to include('application/json')
    end

    it 'includes success flag in all responses' do
      get :index
      json_response = JSON.parse(response.body)
      expect(json_response).to have_key('success')
    end

    it 'includes data in successful responses' do
      get :index
      json_response = JSON.parse(response.body)
      expect(json_response).to have_key('data')
    end

    it 'includes meta in response structure' do
      get :index
      json_response = JSON.parse(response.body)
      expect(json_response).to have_key('meta')
    end
  end
end
