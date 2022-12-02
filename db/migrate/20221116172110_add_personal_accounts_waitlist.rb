class AddPersonalAccountsWaitlist < ActiveRecord::Migration[6.1]
  def change
    Waitlist.create(name: 'personal_account')
  end
end
