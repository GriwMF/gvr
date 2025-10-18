# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::PostsController, type: :controller do
  let!(:user) { User.create!(name: 'John Doe', email: 'john@example.com', bio: 'Test bio') }
  let!(:other_user) { User.create!(name: 'Jane Smith', email: 'jane@example.com') }
  
  let!(:published_post) do
    user.posts.create!(
      title: 'Published Post Title',
      content: 'This is a published post with enough content to meet validation requirements',
      published: true,
      published_at: 2.days.ago
    )
  end
  
  let!(:draft_post) do
    user.posts.create!(
      title: 'Draft Post Title',
      content: 'This is a draft post with enough content to meet validation requirements',
      published: false
    )
  end
  
  let!(:other_user_post) do
    other_user.posts.create!(
      title: 'Other User Post',
      content: 'This is another user post with enough content to meet validation requirements',
      published: true,
      published_at: 1.day.ago
    )
  end
  
  let!(:comment) do
    published_post.comments.create!(
      content: 'This is a comment on the published post',
      user: other_user
    )
  end

  describe 'GET #index' do
    it 'returns all posts with success response' do
      get :index
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['success']).to be true
      expect(json_response['data']).to be_an(Array)
      expect(json_response['data'].length).to eq(3)
      
      post_titles = json_response['data'].map { |p| p['title'] }
      expect(post_titles).to include('Published Post Title', 'Draft Post Title', 'Other User Post')
    end

    it 'filters published posts only when published_only=true' do
      get :index, params: { published_only: 'true' }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['data'].length).to eq(2)
      published_titles = json_response['data'].map { |p| p['title'] }
      expect(published_titles).to include('Published Post Title', 'Other User Post')
      expect(published_titles).not_to include('Draft Post Title')
    end

    it 'filters posts by user_id when provided' do
      get :index, params: { user_id: user.id }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['data'].length).to eq(2)
      user_ids = json_response['data'].map { |p| p['user_id'] }
      expect(user_ids).to all(eq(user.id))
    end

    it 'orders posts by publication date when order_by=published_at' do
      get :index, params: { order_by: 'published_at', published_only: 'true' }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['data'].length).to eq(2)
      # Should be ordered by published_at desc (most recent first)
      expect(json_response['data'].first['title']).to eq('Other User Post')
      expect(json_response['data'].last['title']).to eq('Published Post Title')
    end

    it 'limits posts when limit parameter is provided' do
      get :index, params: { limit: 1 }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['data'].length).to eq(1)
    end

    it 'combines filters correctly' do
      get :index, params: { user_id: user.id, published_only: 'true', limit: 1 }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['data'].length).to eq(1)
      expect(json_response['data'].first['user_id']).to eq(user.id)
      expect(json_response['data'].first['published']).to be true
    end
  end

  describe 'GET #show' do
    context 'when post exists' do
      it 'returns the post with detailed information' do
        get :show, params: { id: published_post.id }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']['id']).to eq(published_post.id)
        expect(json_response['data']['title']).to eq('Published Post Title')
        expect(json_response['data']['content']).to eq('This is a published post with enough content to meet validation requirements')
        expect(json_response['data']['published']).to be true
        expect(json_response['data']['user']['id']).to eq(user.id)
        expect(json_response['data']['comments']).to be_an(Array)
        expect(json_response['data']['comments'].length).to eq(1)
        expect(json_response['data']['comments_count']).to eq(1)
      end

      it 'includes user information in the response' do
        get :show, params: { id: published_post.id }
        
        json_response = JSON.parse(response.body)
        user_data = json_response['data']['user']
        
        expect(user_data['id']).to eq(user.id)
        expect(user_data['name']).to eq('John Doe')
        expect(user_data['email']).to eq('john@example.com')
        expect(user_data['display_name']).to eq('John Doe')
      end

      it 'includes comment details in the response' do
        get :show, params: { id: published_post.id }
        
        json_response = JSON.parse(response.body)
        comment_data = json_response['data']['comments'].first
        
        expect(comment_data['id']).to eq(comment.id)
        expect(comment_data['content']).to eq('This is a comment on the published post')
        expect(comment_data['user']['id']).to eq(other_user.id)
        expect(comment_data['user']['name']).to eq('Jane Smith')
      end
    end

    context 'when post does not exist' do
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
          post: {
            title: 'New Post Title',
            content: 'This is a new post with enough content to meet validation requirements',
            user_id: user.id,
            published: true
          }
        }
      end

      it 'creates a new post and returns success response' do
        expect {
          post :create, params: valid_params
        }.to change(Post, :count).by(1)
        
        expect(response).to have_http_status(:created)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']['title']).to eq('New Post Title')
        expect(json_response['data']['content']).to eq('This is a new post with enough content to meet validation requirements')
        expect(json_response['data']['published']).to be true
        expect(json_response['data']['user_id']).to eq(user.id)
        expect(json_response['data']['published_at']).to be_present
      end

      it 'creates a draft post when published is false' do
        draft_params = valid_params.deep_dup
        draft_params[:post][:published] = false
        
        post :create, params: draft_params
        
        expect(response).to have_http_status(:created)
        json_response = JSON.parse(response.body)
        
        expect(json_response['data']['published']).to be false
        expect(json_response['data']['published_at']).to be_nil
      end
    end

    context 'with invalid parameters' do
      let(:invalid_params) do
        {
          post: {
            title: 'Hi', # Too short
            content: 'Short', # Too short
            user_id: user.id
          }
        }
      end

      it 'does not create a post and returns validation errors' do
        expect {
          post :create, params: invalid_params
        }.not_to change(Post, :count)
        
        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Validation failed')
        expect(json_response['errors']).to be_an(Array)
        expect(json_response['errors']).to include(match(/Title is too short/))
        expect(json_response['errors']).to include(match(/Content is too short/))
      end
    end

    context 'when user does not exist' do
      let(:nonexistent_user_params) do
        {
          post: {
            title: 'New Post Title',
            content: 'This is a new post with enough content to meet validation requirements',
            user_id: 999999
          }
        }
      end

      it 'returns user not found error' do
        expect {
          post :create, params: nonexistent_user_params
        }.not_to change(Post, :count)
        
        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('User not found')
      end
    end

    context 'when published is true but published_at validation fails' do
      let(:published_without_date_params) do
        {
          post: {
            title: 'Published Post Title',
            content: 'This is a published post with enough content to meet validation requirements',
            user_id: user.id,
            published: true
          }
        }
      end

      it 'automatically sets published_at when published is true' do
        post :create, params: published_without_date_params
        
        expect(response).to have_http_status(:created)
        json_response = JSON.parse(response.body)
        
        expect(json_response['data']['published_at']).to be_present
      end
    end
  end

  describe 'PATCH #update' do
    context 'with valid parameters' do
      let(:update_params) do
        {
          id: published_post.id,
          post: {
            title: 'Updated Post Title',
            content: 'This is updated content with enough text to meet validation requirements'
          }
        }
      end

      it 'updates the post and returns success response' do
        patch :update, params: update_params
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']['title']).to eq('Updated Post Title')
        expect(json_response['data']['content']).to eq('This is updated content with enough text to meet validation requirements')
        
        published_post.reload
        expect(published_post.title).to eq('Updated Post Title')
        expect(published_post.content).to eq('This is updated content with enough text to meet validation requirements')
      end

      it 'can publish a draft post' do
        patch :update, params: { id: draft_post.id, post: { published: true } }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['data']['published']).to be true
        expect(json_response['data']['published_at']).to be_present
        
        draft_post.reload
        expect(draft_post.published).to be true
        expect(draft_post.published_at).to be_present
      end

      it 'can unpublish a published post' do
        patch :update, params: { id: published_post.id, post: { published: false } }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['data']['published']).to be false
        expect(json_response['data']['published_at']).to be_nil
        
        published_post.reload
        expect(published_post.published).to be false
        expect(published_post.published_at).to be_nil
      end
    end

    context 'with invalid parameters' do
      let(:invalid_update_params) do
        {
          id: published_post.id,
          post: {
            title: 'Hi', # Too short
            content: 'Short' # Too short
          }
        }
      end

      it 'does not update the post and returns validation errors' do
        original_title = published_post.title
        patch :update, params: invalid_update_params
        
        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Validation failed')
        
        published_post.reload
        expect(published_post.title).to eq(original_title)
      end
    end

    context 'when post does not exist' do
      it 'returns not found error' do
        patch :update, params: { id: 999999, post: { title: 'New Title' } }
        
        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Record not found')
      end
    end

    context 'when trying to update user_id' do
      it 'ignores user_id in update params' do
        original_user_id = published_post.user_id
        patch :update, params: { 
          id: published_post.id, 
          post: { 
            title: 'Updated Title',
            user_id: other_user.id 
          } 
        }
        
        expect(response).to have_http_status(:ok)
        published_post.reload
        expect(published_post.user_id).to eq(original_user_id)
        expect(published_post.title).to eq('Updated Title')
      end
    end
  end

  describe 'DELETE #destroy' do
    context 'when post exists' do
      it 'deletes the post and returns success message' do
        expect {
          delete :destroy, params: { id: published_post.id }
        }.to change(Post, :count).by(-1)
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']['message']).to eq('Post deleted successfully')
      end

      it 'also deletes associated comments' do
        expect {
          delete :destroy, params: { id: published_post.id }
        }.to change(Comment, :count).by(-1)
      end
    end

    context 'when post does not exist' do
      it 'returns not found error' do
        delete :destroy, params: { id: 999999 }
        
        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Record not found')
      end
    end
  end

  describe 'GET #popular' do
    it 'returns popular published posts with default limit' do
      get :popular
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['success']).to be true
      expect(json_response['data']).to be_an(Array)
      expect(json_response['data'].length).to eq(2) # Only published posts
      
      # Should not include draft posts
      post_titles = json_response['data'].map { |p| p['title'] }
      expect(post_titles).to include('Published Post Title', 'Other User Post')
      expect(post_titles).not_to include('Draft Post Title')
    end

    it 'respects custom limit parameter' do
      get :popular, params: { limit: 1 }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['data'].length).to eq(1)
    end

    it 'orders posts by creation date (recent first)' do
      get :popular
      
      json_response = JSON.parse(response.body)
      
      # Should be ordered by created_at desc (most recent first)
      expect(json_response['data'].first['title']).to eq('Other User Post')
      expect(json_response['data'].last['title']).to eq('Published Post Title')
    end
  end

  describe 'GET #recent' do
    it 'returns recent posts with default settings' do
      get :recent
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['success']).to be true
      expect(json_response['data']).to be_an(Array)
      expect(json_response['data'].length).to eq(2) # Only published posts by default
      
      post_titles = json_response['data'].map { |p| p['title'] }
      expect(post_titles).to include('Published Post Title', 'Other User Post')
      expect(post_titles).not_to include('Draft Post Title')
    end

    it 'includes draft posts when published_only=false' do
      get :recent, params: { published_only: 'false' }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['data'].length).to eq(3)
      post_titles = json_response['data'].map { |p| p['title'] }
      expect(post_titles).to include('Published Post Title', 'Other User Post', 'Draft Post Title')
    end

    it 'respects custom limit parameter' do
      get :recent, params: { limit: 1 }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['data'].length).to eq(1)
    end

    it 'orders posts by creation date (recent first)' do
      get :recent, params: { published_only: 'false' }
      
      json_response = JSON.parse(response.body)
      
      # Should be ordered by created_at desc (most recent first)
      # Other user post was created last
      expect(json_response['data'].first['title']).to eq('Other User Post')
    end
  end

  describe 'GET #comments' do
    context 'when post exists' do
      it 'returns all comments for the post' do
        get :comments, params: { id: published_post.id }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']).to be_an(Array)
        expect(json_response['data'].length).to eq(1)
        expect(json_response['data'].first['content']).to eq('This is a comment on the published post')
        expect(json_response['data'].first['user']['id']).to eq(other_user.id)
      end

      it 'limits comments when limit parameter is provided' do
        # Create additional comment
        published_post.comments.create!(
          content: 'Another comment on the published post',
          user: user
        )
        
        get :comments, params: { id: published_post.id, limit: 1 }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['data'].length).to eq(1)
      end

      it 'returns empty array for post with no comments' do
        get :comments, params: { id: draft_post.id }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['data']).to be_an(Array)
        expect(json_response['data'].length).to eq(0)
      end
    end

    context 'when post does not exist' do
      it 'returns not found error' do
        get :comments, params: { id: 999999 }
        
        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Record not found')
      end
    end
  end

  describe 'parameter handling' do
    context 'when required post parameter is missing in create' do
      it 'returns bad request error' do
        post :create, params: {}
        
        expect(response).to have_http_status(:bad_request)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to include('param is missing or the value is empty or invalid: post')
      end
    end

    context 'when required post parameter is missing in update' do
      it 'returns bad request error' do
        patch :update, params: { id: published_post.id }
        
        expect(response).to have_http_status(:bad_request)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to include('param is missing or the value is empty or invalid: post')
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

    it 'includes computed fields in post serialization' do
      get :show, params: { id: published_post.id }
      json_response = JSON.parse(response.body)
      post_data = json_response['data']
      
      expect(post_data).to have_key('excerpt')
      expect(post_data).to have_key('reading_time')
      expect(post_data).to have_key('published_recently')
      expect(post_data).to have_key('comments_count')
      expect(post_data['reading_time']).to be_a(Integer)
      expect(post_data['published_recently']).to be_in([true, false])
    end
  end
end
