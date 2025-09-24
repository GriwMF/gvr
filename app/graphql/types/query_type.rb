# frozen_string_literal: true

module Types
  class QueryType < Types::BaseObject
    field :node, Types::NodeType, null: true, description: "Fetches an object given its ID." do
      argument :id, ID, required: true, description: "ID of the object."
    end

    def node(id:)
      context.schema.object_from_id(id, context)
    end

    field :nodes, [Types::NodeType, null: true], null: true, description: "Fetches a list of objects given a list of IDs." do
      argument :ids, [ID], required: true, description: "IDs of the objects."
    end

    def nodes(ids:)
      ids.map { |id| context.schema.object_from_id(id, context) }
    end

    field :users, [Types::UserType], null: false, description: "Get all users"
    field :user, Types::UserType, null: true, description: "Get a user by ID" do
      argument :id, ID, required: true
    end
    
    field :posts, [Types::PostType], null: false, description: "Get all posts" do
      argument :published_only, Boolean, required: false, default_value: false
      argument :limit, Integer, required: false
      argument :order_by, String, required: false, default_value: "created_at"
    end
    field :post, Types::PostType, null: true, description: "Get a post by ID" do
      argument :id, ID, required: true
    end
    field :popular_posts, [Types::PostType], null: false, description: "Get popular posts by views" do
      argument :limit, Integer, required: false, default_value: 10
    end
    field :recent_posts, [Types::PostType], null: false, description: "Get recent posts" do
      argument :limit, Integer, required: false, default_value: 10
      argument :published_only, Boolean, required: false, default_value: true
    end
    
    field :comments, [Types::CommentType], null: false, description: "Get all comments" do
      argument :post_id, ID, required: false
      argument :user_id, ID, required: false
      argument :limit, Integer, required: false
    end
    field :comment, Types::CommentType, null: true, description: "Get a comment by ID" do
      argument :id, ID, required: true
    end
    
    field :user_with_posts_and_comments, Types::UserType, null: true, description: "Get user with all posts and comments (for N+1 testing)" do
      argument :id, ID, required: true
    end
    
    def users
      User.includes(:posts, :comments).all
    end
    
    def user(id:)
      User.find_by(id: id)
    end
    
    def posts(published_only:, limit: nil, order_by:)
      scope = Post.includes(:user, :comments)
      scope = scope.published if published_only
      
      scope = case order_by
              when "published_at"
                scope.by_publication_date
              else
                scope.recent
              end
      
      scope = scope.limit(limit) if limit
      scope
    end
    
    def post(id:)
      Post.includes(:user, :comments).find_by(id: id)
    end
    
    def popular_posts(limit:)
      Post.published.includes(:user, :comments).recent.limit(limit)
    end
    
    def recent_posts(limit:, published_only:)
      scope = Post.includes(:user, :comments).recent
      scope = scope.published if published_only
      scope.limit(limit)
    end
    
    def comments(post_id: nil, user_id: nil, limit: nil)
      scope = Comment.includes(:user, :post)
      scope = scope.where(post_id: post_id) if post_id
      scope = scope.where(user_id: user_id) if user_id
      scope = scope.limit(limit) if limit
      scope.recent
    end
    
    def comment(id:)
      Comment.includes(:user, :post).find_by(id: id)
    end
    
    def user_with_posts_and_comments(id:)
      User.includes(posts: [:comments], comments: [:post]).find_by(id: id)
    end
  end
end
