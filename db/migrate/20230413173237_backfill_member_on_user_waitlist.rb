class BackfillMemberOnUserWaitlist < ActiveRecord::Migration[6.1]
  def change
    WaitlistSignup.update_all(
      "member_type = 'User', member_id = user_id"
    )
  end
end
