class RenameUserIdOnWaitlistSignups < ActiveRecord::Migration[6.1]
  def change
    remove_index :waitlist_signups, [:user_id, :waitlist_id]
    rename_column :waitlist_signups, :user_id, :creator_id
    change_column :waitlist_signups, :member_type, :string, null: false
    change_column :waitlist_signups, :member_id, :string, null: false
    add_index :waitlist_signups, [:member_id, :member_type, :waitlist_id], unique: true, name: 'member_waitlist_idx'
  end
end
