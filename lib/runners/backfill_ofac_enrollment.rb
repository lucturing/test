users =
  begin
    User
      .joins(:accounts)
      .left_joins(:monitoring_enrollments)
      .merge(::Account.open.not_demo)
      .where(monitoring_enrollments: { enrolled_at: nil })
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
            .where("kyc_data.alloy->>'entity_token' IS NOT NULL")
            .last
        next if pa.blank?

        PersonApplications::OfacEnrollmentJob.perform_later(
          person_application_id: pa.id
        )
      end
      puts "\n-- * going to sleep now for a second and a half * --\n"
      sleep(5)
    end
end

missing_kyc_data_users =
  begin
    User
      .joins(:accounts, :person_applications)
      .left_joins(person_applications: :kyc_datum)
      .merge(::Account.open.not_demo)
      .where(kyc_data: { id: nil })
      .distinct
  end

missing_kyc_data_users
  .includes(:person_applications)
  .each do |user|
    with_external_ids = user.person_applications.where.not(external_id: nil)
    with_external_ids.each do |pa|
      kyc_datum = KycDatum.find_by(object_id: pa.external_id)
      next unless kyc_datum.present?

      kyc_datum.update(person_application: pa)
    end
  end
