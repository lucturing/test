class AddMetadataToWaitlistSignup < ActiveRecord::Migration[6.1]
  def change
    add_column :waitlist_signups, :metadata, :jsonb, default: {}, null: false
  end
end
