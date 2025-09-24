class CreatePosts < ActiveRecord::Migration[8.0]
  def change
    create_table :posts do |t|
      t.string :title, null: false
      t.text :content, null: false
      t.references :user, null: false, foreign_key: true
      t.boolean :published, default: false, null: false
      t.datetime :published_at

      t.timestamps
    end
    
    add_index :posts, :published
    add_index :posts, :published_at
    add_index :posts, :created_at
    add_index :posts, [:user_id, :published]
    add_index :posts, [:published, :published_at]
  end
end
