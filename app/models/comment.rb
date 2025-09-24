class Comment < ApplicationRecord
  belongs_to :user
  belongs_to :post

  validates :content, presence: true, length: { minimum: 1, maximum: 1000 }
  
  scope :recent, -> { order(created_at: :desc) }
  scope :for_post, ->(post) { where(post: post) }

  def excerpt(length = 100)
    content.truncate(length)
  end
end
