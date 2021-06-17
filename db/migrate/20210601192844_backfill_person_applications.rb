class BackfillPersonApplications < ActiveRecord::Migration[6.1]
  def up
    User.where.not(tp_id: nil).map do |user|
      user.person_applications.create(
        external_id: user.tp_id,
        submitted_at: user.created_at,
        bank_client: 'miser'
      )
    end
  end

  def down
    PersonApplication.delete_all
  end
end
