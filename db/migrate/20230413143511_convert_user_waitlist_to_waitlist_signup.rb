class ConvertUserWaitlistToWaitlistSignup < ActiveRecord::Migration[6.1]
  def change
    rename_table :user_waitlists, :waitlist_signups
    add_reference :waitlist_signups, :member, polymorphic: true, index: true
    change_column_null :waitlist_signups, :user_id, true
  end
end
