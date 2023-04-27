class BackfillEmailFromTempEmail < ActiveRecord::Migration[6.1]
  def change
    # User.update_all('email = temp_email')
  end
end
