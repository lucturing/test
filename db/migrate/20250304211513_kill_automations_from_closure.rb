class KillAutomationsFromClosure < ActiveRecord::Migration[7.0]
  def change
    Automation.not_deleted.joins(:account).where(account: { status: 'closed' }).map do |automation|
      Automations::Destroyer.new(
        automation:,
        editor: Admin.system_account
      ).process
    end
  end
end
