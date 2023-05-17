class ChangeWaitlistDataType < ActiveRecord::Migration[7.0]
  def change
    change_column :waitlist_signups, :member_id, :integer, using: 'member_id::integer', null: false
  end
end
