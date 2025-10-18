# frozen_string_literal: true

module Types
  class PostType < Types::BaseObject
    field :id, ID, null: false
    field :title, String, null: false
    field :content, String, null: false
    field :user_id, Integer, null: false
    field :published, Boolean, null: false
    field :published_at, GraphQL::Types::ISO8601DateTime
    field :created_at, GraphQL::Types::ISO8601DateTime, null: false
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: false
    
    field :excerpt, String, null: false do
      argument :length, Integer, required: false, default_value: 150
    end
    field :reading_time, Integer, null: false
    field :comments_count, Integer, null: false
    field :published_recently, Boolean, null: false do
      argument :days, Integer, required: false, default_value: 7
    end
    
    field :user, Types::UserType, null: false
    field :comments, [Types::CommentType], null: false
    
    def excerpt(length:)
      object.excerpt(length)
    end
    
    def reading_time
      object.reading_time
    end
    
    def comments_count
      object.comments_count
    end
    
    
    def published_recently(days:)
      object.published_recently?(days)
    end
    
    def user
      object.user
    end
    
    def comments
      object.comments.includes(:user)
    end
  end
end
