# frozen_string_literal: true

module Mutations
  class CreateComment < BaseMutation
    # Return fields
    field :comment, Types::CommentType, null: true
    field :errors, [String], null: false
    
    # Arguments
    argument :content, String, required: true
    argument :user_id, ID, required: true
    argument :post_id, ID, required: true
    argument :parent_id, ID, required: false
    
    def resolve(content:, user_id:, post_id:, parent_id: nil)
      user = User.find_by(id: user_id)
      post = Post.find_by(id: post_id)
      parent = parent_id ? Comment.find_by(id: parent_id) : nil
      
      errors = []
      errors << "User not found" unless user
      errors << "Post not found" unless post
      errors << "Parent comment not found" if parent_id && !parent
      errors << "Parent comment must belong to the same post" if parent && parent.post_id != post&.id
      
      if errors.any?
        return {
          comment: nil,
          errors: errors
        }
      end
      
      comment = Comment.new(
        content: content,
        user: user,
        post: post,
        parent: parent
      )
      
      if comment.save
        {
          comment: comment,
          errors: []
        }
      else
        {
          comment: nil,
          errors: comment.errors.full_messages
        }
      end
    end
  end
end
