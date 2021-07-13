require 'rails_helper'

RSpec.describe FboMigration::AccountCreator do
  include ActiveJob::TestHelper
  before { ActiveJob::Base.queue_adapter = :test }
  let!(:user) do
    create :user, :with_partner, :with_account, team_name: 'Awesome sauce'
  end
  let(:miser_account) { user.accounts.miser.first }
  let!(:partner) { user.partner }

  let!(:opt_in_info) do
    [user, partner].map do |u|
      u.create_fbo_pending_migration!(
        account: miser_account,
        date_of_birth: '1999-12-31',
        ssn_token: 'tkn_0hithere123',
        ssn_last_4: '4321',
        city: 'Bozzzeman',
        state: 'Montana',
        street_address_1: 'Meow St',
        zipcode: '10101'
      )
    end
  end

  let(:idem_key) do
    Base64.encode64("#{user.id},#{partner.id}-personal_checking-fbo-1")
  end

  let(:fbo_client) do
    instance_double(
      'Vault::Client',
      person_application_api:
        instance_double(
          'Vault::Interfaces::Treasury::PersonApplication',
          create: pa_success
        ),
      apply_api:
        instance_double(
          'Vault::Interfaces::Treasury::Apply',
          create: apply_success
        )
    )
  end
  let(:pa_success) do
    double(
      :pa_success,
      success?: true, data: double(:data, id: SecureRandom.hex)
    )
  end
  let(:apply_success) do
    double(
      :apply_success,
      success?: true,
      status: 200,
      data:
        double(
          :data,
          id: 'tp-account-app-id',
          status: Treasury::Utils::APPROVED_STATUS,
          account_id: 'tp-account-id',
          bankdata: { 'kyc_person_status' => Treasury::Utils::APPROVED_STATUS }
        )
    )
  end
  let(:tp_account) do
    double(
      :tp_account,
      success?: true,
      data:
        double(
          :data,
          id: 'tp-account-id',
          status: 'approved',
          account_id: 'tp-account-id',
          account_number: '12345678910',
          name: 'Bananas McClane',
          available_balance: 0,
          funded: false,
          locked: false,
          account_type: 'joint-checking',
          bankdata: { 'kyc_person_status' => Treasury::Utils::APPROVED_STATUS }
        )
    )
  end

  before do
    [user, partner].each do |u|
      u.profile.update!(
        date_of_birth: '1999-12-31',
        ssn_token: 'tkn_0hithere123',
        ssn_last_4: '4321',
        city: 'Bozzzeman',
        state: 'Montana',
        street_address_1: 'Meow St',
        zipcode: '10101'
      )
    end

    allow(Vault::Client).to receive(:new).with(
      context: Vault::Client::TP_FBO_KEY
    ).and_return(fbo_client)
  end

  context 'with a miser account' do
    subject { described_class.new(miser_account: miser_account) }
    context 'happy path' do
      it 'returns true and has no errors' do
        expect(subject.process).to be true
        expect(subject.errors).to eq []
      end

      it 'creates & submits person applications for account users' do
        expect(fbo_client.person_application_api).to receive(:create).with(
          params: {
            citizenship: user.profile.citizenship,
            date_of_birth: user.profile.date_of_birth,
            email_address: user.email,
            first_name: user.first_name,
            last_name: user.last_name,
            middle_name: nil,
            phone_number: user.phone_number,
            physical_address: {
              street_line_1: opt_in_info.first.street_address_1,
              street_line_2: opt_in_info.first.street_address_2,
              city: opt_in_info.first.city,
              state: opt_in_info.first.state,
              postal_code: opt_in_info.first.zipcode
            },
            tin: user.profile.ssn_token,
            userdata: { user_id: user.id }
          }
        ).and_return(pa_success)

        expect(fbo_client.person_application_api).to receive(:create).with(
          params: {
            citizenship: partner.profile.citizenship,
            date_of_birth: partner.profile.date_of_birth,
            email_address: partner.email,
            first_name: partner.first_name,
            last_name: partner.last_name,
            middle_name: nil,
            phone_number: partner.phone_number,
            physical_address: {
              street_line_1: opt_in_info.last.street_address_1,
              street_line_2: opt_in_info.last.street_address_2,
              city: opt_in_info.last.city,
              state: opt_in_info.last.state,
              postal_code: opt_in_info.last.zipcode
            },
            tin: partner.profile.ssn_token,
            userdata: { user_id: partner.id }
          }
        ).and_return(pa_success)

        expect { subject.process }.to(change { PersonApplication.count }.by(2))
      end

      it 'creates & submits an account application for account users' do
        expect(fbo_client.apply_api).to receive(:create).with(
          idempotency_key: idem_key,
          params: {
            primary_person_application_id: pa_success.data.id,
            product: AccountApplication::PRODUCT,
            person_applications: [
              { id: pa_success.data.id, roles: %w[owner signer] },
              { id: pa_success.data.id, roles: %w[owner signer] }
            ]
          }
        ).and_return apply_success

        expect { subject.process }.to(change { AccountApplication.count }.by(1))
      end

      it 'marks the account & team migrations started' do
        expect { subject.process }.to(
          change do
            [
              miser_account.migration_to_started?,
              miser_account.team.migration_to_started?
            ]
          end.from([false, false]).to([true, true])
        )
      end

      context 'account doesnt exist yet' do
        it 'queues up a job to create a new team' do
          Timecop.freeze(Time.current) do
            expect { subject.process }.to enqueue_job(
              FboMigration::TeamCreatorJob
            ).at(2.minutes.from_now).with(
              account_application_id: a_kind_of(Integer)
            )

            expect {
              perform_enqueued_jobs(only: FboMigration::TeamCreatorJob)
            }.to raise_error(SafeJobRetryError)
          end
        end
      end

      context 'account gets created' do
        let(:application) do
          AccountApplication.find_by(idempotency_key: idem_key)
        end
        let(:account) { create :account, :fbo, owners: [user, partner] }

        it 'queues up a job to create a new team' do
          Timecop.freeze(Time.current) do
            expect { subject.process }.to enqueue_job(
              FboMigration::TeamCreatorJob
            ).at(2.minutes.from_now).with(
              account_application_id: a_kind_of(Integer)
            )

            application.update!(account: account)
            perform_enqueued_jobs(only: FboMigration::TeamCreatorJob)

            expect(user.teams.count).to eq 2
          end
        end

        it 'properly records migration once job runs successfully' do
          Timecop.freeze(Time.current) do
            subject.process

            application.update!(account: account)
            perform_enqueued_jobs(only: FboMigration::TeamCreatorJob)

            expect(miser_account.reload.migrated_to).to eq account
            expect(miser_account.team.reload.migrated_to).to be_kind_of(Team)
          end
        end
      end

      context 'address information has changed' do
        before do
          user.profile.update!(
            city: 'Gumdrop Mountains',
            state: 'Candyland',
            street_address_1: 'Candy Cane Lane',
            zipcode: '10101'
          )
        end

        it 'updates the address on the users profile' do
          expect { subject.process }.to(
            change do
              user.profile.reload.slice(
                :city,
                :state,
                :street_address_1,
                :zipcode
              ).symbolize_keys
            end.from(
              city: 'Gumdrop Mountains',
              state: 'Candyland',
              street_address_1: 'Candy Cane Lane',
              zipcode: '10101'
            ).to(
              city: 'Bozzzeman',
              state: 'Montana',
              street_address_1: 'Meow St',
              zipcode: '10101'
            )
          )
        end
      end
    end

    context 'with no pending FBO migration' do
      let!(:opt_in_info) { nil }
      it 'returns false with an error' do
        expect(subject.process).to be false
        expect(subject.errors.first.to_s).to eq(
          described_class::MissingOptIn.new(
            "User ##{user.id} has not opted in to FBO account"
          ).to_s
        )
      end
    end

    context 'with a mismatched SSN' do
      before { user.profile.update!(ssn_last_4: '9999') }

      it 'returns false with an error' do
        expect(subject.process).to be false
        expect(subject.errors.first.to_s).to eq(
          described_class::SsnMismatchError.new(
            "User ##{user.id} has mismatched SSN last 4, aborting migration"
          ).to_s
        )
      end
    end

    context 'with a failure for PersonApplication' do
      before do
        allow_any_instance_of(PersonApplications::Submitter).to receive(
          :process
        ).and_return(false)
      end

      it 'returns false with an error' do
        expect(subject.process).to be false
        expect(subject.errors.first.to_s).to eq(
          described_class::ApplicationSubmitFailed.new(
            "Person Application submission failed for users (#{user.id}, #{
              partner.id
            })"
          ).to_s
        )
      end
    end

    context 'with a TP error for PersonApplication' do
      let(:pa_fail) do
        double(
          :pa_fail,
          success?: false, to_h: { success: false }, data: { success: false }
        )
      end
      before do
        allow(fbo_client.person_application_api).to receive(:create).and_return(
          pa_fail
        )
      end

      it 'returns false with an error' do
        expect(subject.process).to be false
        expect(subject.errors.first.to_s).to eq(
          Treasury::Errors::PersonApplicationError.new(pa_fail.to_h).to_s
        )
      end
    end

    context 'with a TP error for AccountApplication' do
      let(:application) do
        AccountApplication.find_by(idempotency_key: idem_key)
      end
      let(:apply_fail) do
        double(:apply_fail, success?: false, to_h: { success: false })
      end
      before do
        allow(fbo_client.apply_api).to receive(:create).and_return(apply_fail)
      end

      it 'returns false with an error' do
        expect(subject.process).to be false
        expect(subject.errors.first.to_s).to eq(
          FboMigration::AccountCreator::ApplicationSubmitFailed.new(
            "AccountApplication ##{application.id} was not submitted to TP."
          ).to_s
        )
      end
    end
  end
end
