class AddNotifFlagToReports < ActiveRecord::Migration[6.1]
  def change
    add_column :reports, :notify_requester, :boolean, default: true
  end
end
