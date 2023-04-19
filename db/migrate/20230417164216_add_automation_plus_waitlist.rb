class AddAutomationPlusWaitlist < ActiveRecord::Migration[6.1]
  def change
    Waitlist.create(name: 'automation_plus')
  end
end
