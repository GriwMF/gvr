class User < ApplicationRecord
  has_many :posts, dependent: :destroy
  has_many :comments, dependent: :destroy
  has_many :published_posts, -> { where(published: true) }, class_name: 'Post'
  
  validates :name, presence: true, length: { minimum: 2, maximum: 50 }
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :bio, length: { maximum: 500 }
  validates :avatar_url, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]), allow_blank: true }
  
  scope :recent, -> { order(created_at: :desc) }
  scope :with_posts, -> { joins(:posts).distinct }
  scope :active_users, -> { joins(:posts).where(posts: { published: true }).distinct }
  
  def posts_count
    posts.count
  end
  
  def published_posts_count
    published_posts.count
  end
  
  def comments_count
    comments.count
  end
  
  def recent_posts(limit = 5)
    posts.published.order(created_at: :desc).limit(limit)
  end
  
  def display_name
    name.presence || email.split('@').first
  end
end
