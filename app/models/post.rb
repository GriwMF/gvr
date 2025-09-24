class Post < ApplicationRecord
  belongs_to :user
  has_many :comments, dependent: :destroy
  
  validates :title, presence: true, length: { minimum: 5, maximum: 200 }
  validates :content, presence: true, length: { minimum: 10 }
  validates :published_at, presence: true, if: :published?
  
  before_save :set_published_at, if: :will_save_change_to_published?
  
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
    if published? && published_at.blank?
      self.published_at = Time.current
    elsif !published?
      self.published_at = nil
    end
  end
end
