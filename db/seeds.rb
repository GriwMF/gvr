# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

# Clear existing data in development
if Rails.env.development?
  Comment.destroy_all
  Post.destroy_all
  User.destroy_all
end

# Create sample users for GraphQL performance testing
puts "Creating users..."
users = []

10.times do |i|
  user = User.create!(
    name: "User #{i + 1}",
    email: "user#{i + 1}@example.com",
    bio: "This is the bio for user #{i + 1}. Lorem ipsum dolor sit amet, consectetur adipiscing elit.",
    avatar_url: "https://via.placeholder.com/150/#{['FF0000', '00FF00', '0000FF', 'FFFF00', 'FF00FF', '00FFFF'].sample}"
  )
  users << user
end

puts "Created #{users.count} users"

# Create sample posts
puts "Creating posts..."
posts = []

users.each do |user|
  # Each user creates 3-8 posts
  rand(3..8).times do |i|
    published = [true, false].sample
    post = user.posts.create!(
      title: "Post #{i + 1} by #{user.name}",
      content: "This is the content for post #{i + 1} by #{user.name}. " * rand(10..50),
      published: published,
      published_at: published ? rand(30.days).seconds.ago : nil,
    )
    posts << post
  end
end

puts "Created #{posts.count} posts"

# Create sample comments
puts "Creating comments..."
comment_count = 0

posts.select(&:published?).each do |post|
  # Each published post gets 0-15 top-level comments
  rand(0..15).times do
    commenter = users.sample
    comment = post.comments.create!(
      user: commenter,
      content: "This is a comment by #{commenter.name} on #{post.title}. " * rand(1..5),
      likes_count: rand(0..50)
    )
    comment_count += 1
    
    # Some comments get replies (1-3 levels deep)
    if rand < 0.4 # 40% chance of getting replies
      rand(1..3).times do
        replier = users.sample
        reply = post.comments.create!(
          user: replier,
          content: "This is a reply by #{replier.name} to #{commenter.name}'s comment.",
          parent: comment,
          likes_count: rand(0..20)
        )
        comment_count += 1
        
        # Some replies get sub-replies
        if rand < 0.3 # 30% chance of getting sub-replies
          sub_replier = users.sample
          sub_reply = post.comments.create!(
            user: sub_replier,
            content: "This is a sub-reply by #{sub_replier.name}.",
            parent: reply,
            likes_count: rand(0..10)
          )
          comment_count += 1
        end
      end
    end
  end
end

puts "Created #{comment_count} comments"

# Print summary
puts "\n=== SEED DATA SUMMARY ==="
puts "Users: #{User.count}"
puts "Posts: #{Post.count}"
puts "  - Published: #{Post.published.count}"
puts "  - Drafts: #{Post.draft.count}"
puts "Comments: #{Comment.count}"
puts "  - Top-level: #{Comment.top_level.count}"
puts "  - Replies: #{Comment.replies.count}"
puts "\nSeed data created successfully!"
