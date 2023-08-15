class EnrollInAdditionalUpdates < ActiveRecord::Migration[7.0]
  def change
    if ENV['SERVER_ENV'].in?(['production', 'preprod'])
      Webhooks::Register.new.enroll_one('apply.additional-person-application.update')
    end
  end
end
