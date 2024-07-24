def get_confirm
  confirm = nil
  until confirm.in?([true, false])
    begin
      input = STDIN.gets.chomp
      if input.in?(%w[y n])
        confirm = input == 'y'
      else
        puts 'Please enter y or n.'
      end
    end
  end

  confirm
end

def open_account_for(user_ids:, account_type: Account::JOINT_TYPE)
  users = User.where(id: user_ids)
  puts <<~LOG
    Opening an account for #{users.count} users:
    #{users.map { |u| "  ##{u.id} - #{u.name} (#{u.email})" }.join("\n")}
  LOG

  get_confirm

  kyc_model =
    if account_type == Account::JOINT_TYPE
      ENV.fetch('JOINT_KYC_MODEL', Alloy::Utils::ZETA_JOURNEY_V1)
    else
      ENV.fetch('SOLO_KYC_MODEL', Alloy::Utils::ZETA_JOURNEY_V1)
    end
  approved_person_apps = users.map do |user|
    user.person_applications.approved.order(submitted_at: :desc).first
  end

  if approved_person_apps.any?(&:nil?)
    puts 'One or more users do not have an approved person application'
    return
  end

  submitter =
    AccountApplications::Creators::Standard.new(
      person_applications: approved_person_apps,
      account_type:,
      kyc_model:
    )
  begin
    submitter.process
  rescue ActiveRecord::RecordNotUnique
    puts 'Duplicate account application submitted'
  end
  account_app = submitter.account_application

  unless account_app&.persisted?
    puts 'Account application not persisted'
    return account_app
  end

  unless account_app&.in_progress?
    puts "Account application not in progress: #{account_app&.status}"
    return account_app
  end

  puts "Account application submitted: ##{account_app&.id}"
  account_app
end

user_ids = [92_036, 92_064]
