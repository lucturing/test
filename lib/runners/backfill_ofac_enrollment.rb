users =
  begin
    User
      .joins(:accounts, person_applications: :kyc_datum)
      .left_joins(:monitoring_enrollments)
      .merge(::Account.open.not_demo)
      .where(monitoring_enrollments: { enrolled_at: nil })
      .where("kyc_data.alloy_full->>'entity_token' IS NOT NULL")
      .distinct
  end

begin
  users
    .find_in_batches(batch_size: 10)
    .with_index do |batch, i|
      puts <<~MSG
    
    -- * Users remaining: #{users.count} * --
    -- * Running batch #{i}... * --

    MSG
      batch.each do |user|
        pa =
          user
            .person_applications
            .joins(:kyc_datum)
            .where.not(external_id: nil)
            .where("kyc_data.alloy_full->>'entity_token' IS NOT NULL")
            .last

        Alloy::OfacEnrollmentJob.perform_later(person_application_id: pa.id)
      end
      puts "\n-- * going to sleep now for a second and a half * --\n"
      sleep(2)
    end
end
