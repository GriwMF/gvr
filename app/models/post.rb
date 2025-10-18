class Post < ApplicationRecord
  belongs_to :user
  has_many :comments, dependent: :destroy
  
  validates :title, presence: true, length: { minimum: 5, maximum: 200 }
  validates :content, presence: true, length: { minimum: 10 }
  validates :published_at, presence: true, if: :published?
  
  before_validation :set_published_at, if: -> { published? && published_at.blank? }
  before_save :clear_published_at, if: -> { !published? && published_at.present? }
  
  scope :published, -> { where(published: true) }
  scope :draft, -> { where(published: false) }
  scope :recent, -> { order(created_at: :desc) }
  scope :by_publication_date, -> { order(published_at: :desc) }
  scope :with_comments, -> { joins(:comments).distinct }
  
  def comments_count
    comments.count
  end
  
  def excerpt(length = 150)
    content.truncate(length)
  end
  
  def reading_time
    words = content.split.size
    (words / 200.0).ceil
  end
  
  def published_recently?(days = 7)
    published? && published_at && published_at > days.days.ago
  end
  
  private
  
  def set_published_at
    self.published_at = Time.current
  end
  
  def clear_published_at
    self.published_at = nil
  end
end
