require 'rails_helper'

RSpec.describe FboMigration::Accounts::Creator, :include_vault_client do
  # include ActiveJob::TestHelper
  # before { ActiveJob::Base.queue_adapter = :test }
  # let!(:user) do
  #   create :user,
  #          :with_partner,
  #          :with_account,
  #          team_name: 'Awesome sauce',
  #          account_bank_client: Vault::Client::TP_MISER_KEY
  # end
  # let(:miser_account) { user.accounts.miser.first }
  # let!(:miser_team) do
  #   create :team, accounts: [miser_account], members: [user, user.onboarding_partner]
  # end
  # let!(:partner) { user.onboarding_partner }
  # let!(:opt_in_info) do
  #   [user, partner].map do |u|
  #     u.create_fbo_pending_migration!(
  #       account: miser_account,
  #       date_of_birth: '1999-12-31',
  #       ssn_token: 'tkn_0hithere123',
  #       ssn_last_4: '4321',
  #       city: 'Bozzzeman',
  #       state: 'Montana',
  #       street_address_1: 'Meow St',
  #       zipcode: '10101'
  #     )
  #   end
  # end
  # let(:idem_key) do
  #   Base64.encode64("#{user.id},#{partner.id}-personal_checking-fbo-1")
  # end
  # before do
  #   [user, partner].each do |u|
  #     u.profile.update!(
  #       date_of_birth: '1999-12-31',
  #       ssn_token: 'tkn_0hithere123',
  #       ssn_last_4: '4321',
  #       city: 'Bozzzeman',
  #       state: 'Montana',
  #       street_address_1: 'Meow St',
  #       zipcode: '10101'
  #     )
  #   end
  # end
  # context 'with a miser account' do
  #   subject { described_class.new(miser_account: miser_account) }
  #   context 'happy path' do
  #     it 'returns true and has no errors' do
  #       expect(subject.process).to be true
  #       expect(subject.errors).to eq []
  #     end
  #     it 'creates & submits person applications for account users' do
  #       expect(vault_client.person_application_api).to receive(:create)
  #         .with(
  #           params: {
  #             citizenship: user.profile.citizenship,
  #             bankdata: {
  #               ip_address: nil
  #             },
  #             date_of_birth: user.profile.date_of_birth,
  #             email_address: user.email,
  #             first_name: user.first_name,
  #             last_name: user.last_name,
  #             middle_name: nil,
  #             phone_number: user.phone_number,
  #             physical_address: {
  #               street_line_1: opt_in_info.first.street_address_1,
  #               street_line_2: opt_in_info.first.street_address_2,
  #               city: opt_in_info.first.city,
  #               state: opt_in_info.first.state,
  #               postal_code: opt_in_info.first.zipcode
  #             },
  #             tin: user.profile.ssn_token,
  #             userdata: {
  #               user_id: user.id
  #             }
  #           },
  #           proxy: true
  #         )
  #         .and_return(pa_create_response)
  #       expect(vault_client.person_application_api).to receive(:create)
  #         .with(
  #           params: {
  #             citizenship: partner.profile.citizenship,
  #             bankdata: {
  #               ip_address: nil
  #             },
  #             date_of_birth: partner.profile.date_of_birth,
  #             email_address: partner.email,
  #             first_name: partner.first_name,
  #             last_name: partner.last_name,
  #             middle_name: nil,
  #             phone_number: partner.phone_number,
  #             physical_address: {
  #               street_line_1: opt_in_info.last.street_address_1,
  #               street_line_2: opt_in_info.last.street_address_2,
  #               city: opt_in_info.last.city,
  #               state: opt_in_info.last.state,
  #               postal_code: opt_in_info.last.zipcode
  #             },
  #             tin: partner.profile.ssn_token,
  #             userdata: {
  #               user_id: partner.id
  #             }
  #           },
  #           proxy: true
  #         )
  #         .and_return(pa_create_response)
  #       expect { subject.process }.to(change { PersonApplication.count }.by(2))
  #     end
  #     it 'creates & submits an account application for account users' do
  #       expect(vault_client.apply_api).to receive(:create).with(
  #         idempotency_key: idem_key,
  #         params: {
  #           primary_person_application_id: pa_create_response.data.id,
  #           product: AccountApplication::PRODUCT,
  #           person_applications: [
  #             { id: pa_create_response.data.id, roles: %w[owner signer] },
  #             { id: pa_create_response.data.id, roles: %w[owner signer] }
  #           ]
  #         }
  #       ).and_return apply_create_response
  #       expect { subject.process }.to(change { AccountApplication.count }.by(1))
  #       expect(subject.account_application).to have_attributes(
  #         team_id: miser_team.reload.migrated_to.id,
  #         skip_notifications: true,
  #         automatically_issue_cards: true
  #       )
  #     end
  #     it 'marks the account & team migrations started' do
  #       expect { subject.process }.to(
  #         change do
  #             [
  #               miser_account.migration_to_started?,
  #               miser_account.team.migration_to_started?
  #             ]
  #           end
  #           .from([false, false])
  #           .to([true, true])
  #       )
  #     end
  #     context 'account gets created' do
  #       let(:application) do
  #         AccountApplication.find_by(idempotency_key: idem_key)
  #       end
  #       it 'properly records migration once job runs successfully' do
  #         Timecop.freeze(Time.current) do
  #           subject.process
  #           expect(miser_account.team.reload.migrated_to).to be_kind_of(Team)
  #           perform_enqueued_jobs(only: AccountApplications::UpdaterJob)
  #           expect(miser_account.reload.migrated_to).to have_attributes(
  #             class: Account,
  #             status: 'approved',
  #             team: miser_account.team.migrated_to
  #           )
  #         end
  #       end
  #     end
  #     context 'address information has changed' do
  #       before do
  #         user.profile.update!(
  #           city: 'Gumdrop Mountains',
  #           state: 'Candyland',
  #           street_address_1: 'Candy Cane Lane',
  #           zipcode: '10101'
  #         )
  #       end
  #       it 'updates the address on the users profile' do
  #         expect { subject.process }.to(
  #           change do
  #               user
  #                 .profile
  #                 .reload
  #                 .slice(:city, :state, :street_address_1, :zipcode)
  #                 .symbolize_keys
  #             end
  #             .from(
  #               city: 'Gumdrop Mountains',
  #               state: 'Candyland',
  #               street_address_1: 'Candy Cane Lane',
  #               zipcode: '10101'
  #             )
  #             .to(
  #               city: 'Bozzzeman',
  #               state: 'Montana',
  #               street_address_1: 'Meow St',
  #               zipcode: '10101'
  #             )
  #         )
  #       end
  #     end
  #   end
  #   context 'with no pending FBO migration' do
  #     let!(:opt_in_info) { nil }
  #     it 'returns false with an error' do
  #       expect(subject.process).to be false
  #       expect(subject.errors.first.to_s).to eq(
  #         described_class::MissingOptIn.new(
  #           "User ##{user.id} has not opted in to FBO account"
  #         ).to_s
  #       )
  #     end
  #   end
  #   context 'with a mismatched SSN' do
  #     before { user.profile.update!(ssn_last_4: '9999') }
  #     it 'returns false with an error' do
  #       expect(subject.process).to be false
  #       expect(subject.errors.first.to_s).to eq(
  #         described_class::SsnMismatchError.new(
  #           "User ##{user.id} has mismatched SSN last 4, aborting migration"
  #         ).to_s
  #       )
  #     end
  #     it 'rolls back the team & migration objects' do
  #       expect { subject.process }.to_not(change { Team.count })
  #       expect(miser_account.team.reload.migrated_to).to be nil
  #       expect(miser_account.reload.migrated_to).to be nil
  #     end
  #   end
  #   context 'with a failure for PersonApplication' do
  #     before do
  #       allow_any_instance_of(PersonApplications::Submitter).to receive(
  #         :process
  #       ).and_return(false)
  #     end
  #     it 'returns false with an error' do
  #       expect(subject.process).to be false
  #       expect(subject.errors.first.to_s).to eq(
  #         described_class::ApplicationSubmitFailed.new(
  #           "Person Application submission failed for users (#{user.id}, #{
  #             partner.id
  #           })"
  #         ).to_s
  #       )
  #     end
  #     it 'rolls back the team & migration objects' do
  #       expect { subject.process }.to_not(change { Team.count })
  #       expect(miser_account.team.reload.migrated_to).to be nil
  #       expect(miser_account.reload.migrated_to).to be nil
  #     end
  #   end
  #   context 'with a TP error for PersonApplication' do
  #     let(:pa_create_response) do
  #       Vault::Responses::Generic.new(
  #         OpenStruct.new({ status: 500, body: { so: :sad }.to_json })
  #       )
  #     end
  #     it 'returns false with an error' do
  #       expect(subject.process).to be false
  #       expect(subject.errors.first.to_s).to eq(
  #         described_class::ApplicationSubmitFailed.new(
  #           "Person Application submission failed for users (#{user.id}, #{
  #             partner.id
  #           }): {:so=>\"sad\"}"
  #         ).to_s
  #       )
  #     end
  #   end
  #   context 'with a TP error for AccountApplication' do
  #     let(:apply_create_response) do
  #       Vault::Responses::Generic.new(
  #         OpenStruct.new({ status: 500, body: { oh: :no }.to_json })
  #       )
  #     end
  #     let(:application) do
  #       AccountApplication.find_by(idempotency_key: idem_key)
  #     end
  #     it 'returns false with an error' do
  #       expect(subject.process).to be false
  #       expect(subject.errors.first.to_s).to eq(
  #         described_class::ApplicationSubmitFailed.new(
  #           "AccountApplication #{
  #             AccountApplication.last.id
  #           } could not be created via API: Received status 500, body {:oh=>\"no\"}"
  #         ).to_s
  #       )
  #     end
  #   end
  # end
end
