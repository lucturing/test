require 'rails_helper'

RSpec.describe Canary::Monitors::AccountApplications::OfacEnrollmentChecker do
  let(:process) { described_class.new.process }

  describe '#process' do
    context 'with a user who is not enrolled' do
      it 'it creates an error log' do
        user = create(:user)
        account = create(:account, owners: [user])
        person_application = create(:person_application, user: user)

        account_application = account.account_application
        account_application.update(
          person_application_ids: [person_application.id]
        )

        expect { process }.to change(ErrorLog, :count).by(1)
      end
    end

    context 'with a user who has an existing unenrolled monitoring enrollment record' do
      it 'creates an error log' do
        user = create(:user)
        account = create(:account, owners: [user])
        person_application = create(:person_application, user: user)

        account_application = account.account_application
        account_application.update(
          person_application_ids: [person_application.id]
        )

        MonitoringEnrollment.create(
          user: user,
          client: 'alloy',
          monitor_type: 'ofac',
          ref: person_application
        )

        expect { process }.to change(ErrorLog, :count).by(1)
      end
    end

    context 'with a user who is already enrolled' do
      it 'doesnt create an error log' do
        user = create(:user)
        account = create(:account, owners: [user])
        person_application = create(:person_application, user: user)

        account_application = account.account_application
        account_application.update(
          person_application_ids: [person_application.id]
        )

        MonitoringEnrollment.create(
          user: user,
          client: 'alloy',
          monitor_type: 'ofac',
          ref: person_application,
          enrolled_at: 1.minutes.ago
        )

        expect { process }.to_not change(ErrorLog, :count)
      end
    end
  end
end
