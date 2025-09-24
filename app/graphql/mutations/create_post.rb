# frozen_string_literal: true

module Mutations
  class CreatePost < BaseMutation
    # Return fields
    field :post, Types::PostType, null: true
    field :errors, [String], null: false
    
    # Arguments
    argument :title, String, required: true
    argument :content, String, required: true
    argument :user_id, ID, required: true
    argument :published, Boolean, required: false, default_value: false
    
    def resolve(title:, content:, user_id:, published: false)
      user = User.find_by(id: user_id)
      
      unless user
        return {
          post: nil,
          errors: ["User not found"]
        }
      end
      
      post = user.posts.build(
        title: title,
        content: content,
        published: published
      )
      
      if post.save
        {
          post: post,
          errors: []
        }
      else
        {
          post: nil,
          errors: post.errors.full_messages
        }
      end
    end
  end
end
