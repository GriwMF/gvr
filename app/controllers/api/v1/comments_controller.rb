# frozen_string_literal: true

module Api
  module V1
    class CommentsController < BaseController
      before_action :set_comment, only: [:show, :update, :destroy]
      
      # GET /api/v1/comments
      def index
        comments = Comment.includes(:user, :post)
        
        comments = comments.where(post_id: params[:post_id]) if params[:post_id].present?
        comments = comments.where(user_id: params[:user_id]) if params[:user_id].present?
        
        case params[:order_by]
        when 'created_at_asc'
          comments = comments.order(:created_at)
        else
          comments = comments.recent
        end
        
        comments = comments.limit(params[:limit]) if params[:limit].present?
        
        render_success(
          comments.map { |comment| serialize_comment(comment) }
        )
      end
      
      # GET /api/v1/comments/:id
      def show
        render_success(serialize_comment_detailed(@comment))
      end
      
      # POST /api/v1/comments
      def create
        user = User.find_by(id: comment_params[:user_id])
        post = Post.find_by(id: comment_params[:post_id])
        
        errors = []
        errors << "User not found" unless user
        errors << "Post not found" unless post
        
        if errors.any?
          render_error("Validation failed", errors: errors, status: :not_found)
          return
        end
        
        comment = Comment.new(
          content: comment_params[:content],
          user: user,
          post: post
        )
        
        if comment.save
          render_success(serialize_comment_detailed(comment), status: :created)
        else
          render_validation_errors(comment)
        end
      end
      
      # PATCH/PUT /api/v1/comments/:id
      def update
        if @comment.update(content: comment_params[:content])
          render_success(serialize_comment_detailed(@comment))
        else
          render_validation_errors(@comment)
        end
      end
      
      # DELETE /api/v1/comments/:id
      def destroy
        @comment.destroy
        render_success({ message: "Comment deleted successfully" })
      end
      
      private
      
      def set_comment
        @comment = Comment.includes(:user, :post).find(params[:id])
      end
      
      def comment_params
        params.require(:comment).permit(:content, :user_id, :post_id)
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
          },
          post: {
            id: comment.post.id,
            title: comment.post.title,
            published: comment.post.published
          }
        }
      end
      
      def serialize_comment_detailed(comment)
        serialize_comment(comment).merge(
          post: {
            id: comment.post.id,
            title: comment.post.title,
            content: comment.post.content,
            published: comment.post.published,
            published_at: comment.post.published_at,
            user: {
              id: comment.post.user.id,
              name: comment.post.user.name,
              email: comment.post.user.email
            }
          }
        )
      end
    end
  end
end
