# frozen_string_literal: true

module Api
  module V1
    class PostsController < BaseController
      before_action :set_post, only: [:show, :update, :destroy, :comments]
      
      # GET /api/v1/posts
      def index
        posts = Post.includes(:user, :comments)
        
        posts = posts.published if params[:published_only] == 'true'
        posts = posts.where(user_id: params[:user_id]) if params[:user_id].present?
        
        case params[:order_by]
        when 'published_at'
          posts = posts.by_publication_date
        else
          posts = posts.recent
        end
        
        posts = posts.limit(params[:limit]) if params[:limit].present?
        
        render_success(
          posts.map { |post| serialize_post(post) }
        )
      end
      
      # GET /api/v1/posts/:id
      def show
        render_success(serialize_post_detailed(@post))
      end
      
      # POST /api/v1/posts
      def create
        user = User.find_by(id: post_params[:user_id])
        
        unless user
          render_error("User not found", status: :not_found)
          return
        end
        
        post = user.posts.build(post_params.except(:user_id))
        
        if post.save
          render_success(serialize_post_detailed(post), status: :created)
        else
          render_validation_errors(post)
        end
      end
      
      # PATCH/PUT /api/v1/posts/:id
      def update
        if @post.update(post_params.except(:user_id))
          render_success(serialize_post_detailed(@post))
        else
          render_validation_errors(@post)
        end
      end
      
      # DELETE /api/v1/posts/:id
      def destroy
        @post.destroy
        render_success({ message: "Post deleted successfully" })
      end
      
      # GET /api/v1/posts/popular
      def popular
        limit = params[:limit]&.to_i || 10
        posts = Post.published.includes(:user, :comments).recent.limit(limit)
        
        render_success(
          posts.map { |post| serialize_post(post) }
        )
      end
      
      # GET /api/v1/posts/recent
      def recent
        limit = params[:limit]&.to_i || 10
        published_only = params[:published_only] != 'false' # Default to true
        
        posts = Post.includes(:user, :comments).recent
        posts = posts.published if published_only
        posts = posts.limit(limit)
        
        render_success(
          posts.map { |post| serialize_post(post) }
        )
      end
      
      # GET /api/v1/posts/:id/comments
      def comments
        comments = @post.comments.includes(:user, :post).recent
        comments = comments.limit(params[:limit]) if params[:limit].present?
        
        render_success(
          comments.map { |comment| serialize_comment(comment) }
        )
      end
      
      private
      
      def set_post
        @post = Post.includes(:user, :comments).find(params[:id])
      end
      
      def post_params
        params.require(:post).permit(:title, :content, :user_id, :published)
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
            email: post.user.email,
            display_name: post.user.display_name
          }
        }
      end
      
      def serialize_post_detailed(post)
        serialize_post(post).merge(
          comments: post.comments.includes(:user).map { |comment| serialize_comment(comment) }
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
            email: comment.user.email,
            display_name: comment.user.display_name
          }
        }
      end
    end
  end
end
