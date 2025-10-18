# frozen_string_literal: true

module Api
  module V1
    class UsersController < BaseController
      before_action :set_user, only: [:show, :update, :destroy, :posts, :comments, :published_posts, :recent_posts, :with_posts_and_comments]
      
      # GET /api/v1/users
      def index
        users = User.includes(:posts, :comments).all
      
        render_success(
          users.map { |user| serialize_user(user) }
        )
      end
      
      # GET /api/v1/users/:id
      def show
        render_success(serialize_user_detailed(@user))
      end
      
      # POST /api/v1/users
      def create
        user = User.new(user_params)
        
        if user.save
          render_success(serialize_user_detailed(user), status: :created)
        else
          render_validation_errors(user)
        end
      end
      
      # PATCH/PUT /api/v1/users/:id
      def update
        if @user.update(user_params)
          render_success(serialize_user_detailed(@user))
        else
          render_validation_errors(@user)
        end
      end
      
      # DELETE /api/v1/users/:id
      def destroy
        @user.destroy
        render_success({ message: "User deleted successfully" })
      end
      
      # GET /api/v1/users/:id/posts
      def posts
        posts = @user.posts.includes(:user, :comments)
        
        posts = posts.published if params[:published_only] == 'true'
        posts = posts.limit(params[:limit]) if params[:limit].present?
        
        case params[:order_by]
        when 'published_at'
          posts = posts.by_publication_date
        else
          posts = posts.recent
        end
        
        render_success(
          posts.map { |post| serialize_post(post) }
        )
      end
      
      # GET /api/v1/users/:id/comments
      def comments
        comments = @user.comments.includes(:user, :post).recent
        comments = comments.limit(params[:limit]) if params[:limit].present?
        
        render_success(
          comments.map { |comment| serialize_comment(comment) }
        )
      end
      
      # GET /api/v1/users/:id/published_posts
      def published_posts
        posts = @user.published_posts.includes(:user, :comments).recent
        posts = posts.limit(params[:limit]) if params[:limit].present?
        
        render_success(
          posts.map { |post| serialize_post(post) }
        )
      end
      
      # GET /api/v1/users/:id/recent_posts
      def recent_posts
        limit = params[:limit]&.to_i || 5
        posts = @user.recent_posts(limit)
        
        render_success(
          posts.map { |post| serialize_post(post) }
        )
      end
      
      # GET /api/v1/users/:id/with_posts_and_comments
      def with_posts_and_comments
        user_with_associations = User.includes(posts: [:comments], comments: [:post]).find(@user.id)
        
        render_success(serialize_user_with_associations(user_with_associations))
      end
      
      private
      
      def set_user
        @user = User.find(params[:id])
      end
      
      def user_params
        params.require(:user).permit(:name, :email, :bio, :avatar_url)
      end
      
      def serialize_user(user)
        {
          id: user.id,
          name: user.name,
          email: user.email,
          bio: user.bio,
          avatar_url: user.avatar_url,
          display_name: user.display_name,
          posts_count: user.posts_count,
          published_posts_count: user.published_posts_count,
          comments_count: user.comments_count,
          created_at: user.created_at,
          updated_at: user.updated_at
        }
      end
      
      def serialize_user_detailed(user)
        serialize_user(user).merge(
          posts: user.posts.includes(:user, :comments).map { |post| serialize_post(post) },
          comments: user.comments.includes(:user, :post).map { |comment| serialize_comment(comment) }
        )
      end
      
      def serialize_user_with_associations(user)
        {
          id: user.id,
          name: user.name,
          email: user.email,
          bio: user.bio,
          avatar_url: user.avatar_url,
          display_name: user.display_name,
          posts_count: user.posts_count,
          published_posts_count: user.published_posts_count,
          comments_count: user.comments_count,
          created_at: user.created_at,
          updated_at: user.updated_at,
          posts: user.posts.map { |post| serialize_post_with_comments(post) },
          comments: user.comments.map { |comment| serialize_comment_with_post(comment) }
        }
      end
      
      def serialize_post(post)
        {
          id: post.id,
          title: post.title,
          content: post.content,
          user_id: post.user_id,
          published: post.published,
          published_at: post.published_at,
          excerpt: post.excerpt,
          reading_time: post.reading_time,
          comments_count: post.comments_count,
          published_recently: post.published_recently?,
          created_at: post.created_at,
          updated_at: post.updated_at,
          user: {
            id: post.user.id,
            name: post.user.name,
            email: post.user.email
          }
        }
      end
      
      def serialize_post_with_comments(post)
        serialize_post(post).merge(
          comments: post.comments.map { |comment| serialize_comment(comment) }
        )
      end
      
      def serialize_comment(comment)
        {
          id: comment.id,
          content: comment.content,
          user_id: comment.user_id,
          post_id: comment.post_id,
          excerpt: comment.excerpt,
          created_at: comment.created_at,
          updated_at: comment.updated_at,
          user: {
            id: comment.user.id,
            name: comment.user.name,
            email: comment.user.email
          }
        }
      end
      
      def serialize_comment_with_post(comment)
        serialize_comment(comment).merge(
          post: {
            id: comment.post.id,
            title: comment.post.title,
            published: comment.post.published
          }
        )
      end
    end
  end
end
