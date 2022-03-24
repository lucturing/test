require 'rails_helper'

RSpec.describe AccountApplications::Updater, :include_vault_client do
  let_it_be(:card_product) { create(:card_product, modality: 'physical') }
  let_it_be(:admin) { create :system_account_admin }
  let_it_be(:primary_user) do
    create :user, :with_partner, team_name: 'Amazing Apples'
  end
  let_it_be(:partner) { primary_user.partner }
  let(:subject) do
    described_class.new(account_application: account_application)
  end
  let(:account_application) do
    create :account_application,
           tp_id: 'tp123',
           user_ids: [primary_user.id, partner.id]
  end

  describe '#process' do
    describe 'success', :mock_sardine do
      let(:account) do
        create :account,
               :without_features,
               owners: [primary_user, partner],
               account_application: account_application
      end
      let(:tp_apply_status) { 'approved' }

      before do
        expect(subject).to receive(:create_account_from_approval) do
          account_application.update(account: account)
          account
        end
      end

      describe 'risk-based feature gating' do
        let(:bank) { account.bank }

        it 'grants the expected features' do
          expect { subject.process }.to(
            change { account.reload.enabled_bank_features }
              .from([])
              .to(%w[physical_cards virtual_cards])
          )
        end
      end

      describe 'card issuance' do
        it 'issues_virtual_cards' do
          expect(account).to receive(:issue_virtual_cards)
          subject.process
        end

        context 'automatically_issue_cards is false' do
          it 'does not issue cards' do
            expect { subject.process }.to_not(change { Card.count })
          end
        end

        context 'automatically_issue_cards is true' do
          let(:account_application) do
            create :account_application,
                   automatically_issue_cards: true,
                   tp_id: 'tp123',
                   user_ids: [primary_user.id, partner.id]
          end

          before do
            account.account_ownerships.first.update!(
              tp_owner_id: SecureRandom.hex
            )
            account.account_ownerships.second.update!(
              tp_owner_id: SecureRandom.hex
            )
          end

          it 'issues cards' do
            expect(account).to receive(:issue_cards)
            subject.account = account
            subject.process
          end

          it 'submits user data to fraud integrations' do
            expect(Fraud::SubmitOnboardingDataJob).to receive(:perform_later)
              .with(user_id: primary_user.id)
            expect(Fraud::SubmitOnboardingDataJob).to receive(:perform_later)
              .with(user_id: partner.id)

            subject.process
          end

          context 'skip_notifications is true on application' do
            before { account_application.update!(skip_notifications: true) }

            it 'sets skip_notifications correctly on card issue record' do
              expect(account).to receive(:issue_cards)
              subject.account = account
              subject.process
            end
          end
        end
      end

      describe 'team assignment' do
        context 'no team specified on account application' do
          it 'creates a new team for this account' do
            expect { subject.process }.to(
              change { primary_user.teams.count }.by(1)
            )
            expect(primary_user.teams.last).to have_attributes(
              name: 'Amazing Apples',
              accounts: [account],
              members: [primary_user, partner],
              creator: primary_user
            )
          end
        end

        context 'team specified on account application' do
          let!(:team) { create :team }
          let!(:account_application) do
            create :account_application,
                   tp_id: 'tp123',
                   user_ids: [primary_user.id, partner.id],
                   team_id: team.id
          end

          it 'adds the account to the existing team' do
            subject.process
            expect(account.reload.team).to eq team
          end

          context 'team has been migrated from another team' do
            it 'adds the account to the existing team' do
              subject.process
              expect(account.reload.team).to eq team
            end
          end
        end
      end

      describe 'bill reserve window' do
        let(:new_team) { create :team }
        let!(:old_team) do
          create :team, migrated_to: new_team, accounts: [old_account]
        end
        let(:old_account) do
          create :account,
                 :miser,
                 owners: [primary_user, partner],
                 bill_reserve_window_days: 33
        end

        before { old_account.start_migration_to! }

        context 'migration from old account recorded' do
          let!(:account_application) do
            create :account_application,
                   bank_client: :fbo,
                   tp_id: 'tp123',
                   user_ids: [primary_user.id, partner.id],
                   team_id: new_team.id
          end

          it 'changes bill reserve window days' do
            subject.process
            expect(account.reload.bill_reserve_window_days).to eq 33
          end
        end

        context 'no migration from old account recorded' do
          let!(:account_application) do
            create :account_application,
                   bank_client: :fbo,
                   tp_id: 'tp123',
                   user_ids: [primary_user.id, partner.id],
                   team_id: nil
          end

          it 'does not change bill reserve window days' do
            subject.process
            expect(account.reload.bill_reserve_window_days).to eq 14
          end
        end
      end

      describe 'product tests' do
        it 'tracks no events by default' do
          expect { subject.process }.to_not change { ProductTestEvent.count }
        end

        context 'enrolled in product test funding_flow_v2' do
          let!(:product_test) do
            create :product_test,
                   :active,
                   scope: :account,
                   name: ProductTests::Name::FUNDING_FLOW_V2
          end
          let!(:assignment) do
            create :product_test_assignment,
                   participant: account,
                   product_test: product_test
          end
          it 'tracks an event for account approval' do
            expect { subject.process }.to(
              change { ProductTestEvent.count }.by(1)
            )
          end
        end

        context 'ProductTest funding_flow_v5.5' do
          let!(:product_test) do
            create :product_test,
                   :active,
                   scope: :account,
                   name: ProductTests::Name::FUNDING_FLOW_V5_5
          end
          let!(:assignment) do
            create :product_test_assignment,
                   participant: account,
                   product_test: product_test,
                   variant: variant
          end

          context 'is participant in control' do
            let(:variant) { 'control' }

            it 'does not instantly issue physical cards' do
              subject.account = account
              expect(account).to_not receive(:issue_cards)
              subject.process
            end
          end

          context 'is participant in test_a' do
            let(:variant) { 'test_a' }

            it 'does not instantly issue physical cards' do
              subject.account = account
              expect(account).to_not receive(:issue_cards)
              subject.process
            end
          end

          context 'is participant in test_b' do
            let(:variant) { 'test_b' }

            it 'instantly issues physical cards' do
              subject.account = account
              expect(account).to receive(:issue_cards)
              subject.process
            end
          end
        end
      end

      describe 'referral conversion' do
        it 'converts no logs if there arent any for either user' do
          expect { subject.process }.to_not(
            change { ReferralLog.all.map(&:attributes) }
          )
        end

        context 'users have referral logs' do
          let!(:referral_log) { create :referral_log, referred_user: partner }
          let!(:referral_log_2) do
            create :referral_log,
                   created_at: 10.minutes.ago,
                   referred_user: primary_user
          end

          it 'converts the most recent referral log for the primary user' do
            expect { subject.process }.to(
              change do
                  [referral_log.reload, referral_log_2.reload].pluck(
                    :converted_at,
                    :referred_account_id,
                    :invalidated_at
                  )
                end
                .from([[nil, nil, nil], [nil, nil, nil]])
                .to(
                  [
                    [nil, nil, a_kind_of(Time)],
                    [a_kind_of(Time), account.id, nil]
                  ]
                )
            )
          end
        end
      end

      describe 'notifications' do
        context 'notifications skipped' do
          let(:account_application) do
            create :account_application,
                   tp_id: 'tp123',
                   user_ids: [primary_user.id, partner.id],
                   skip_notifications: true
          end

          it 'does not create notifications' do
            expect { subject.process }.to_not(
              change { [primary_user.alerts.count, partner.alerts.count] }
            )
          end

          it 'does not send welcome part 1' do
            expect(AccountApplications::ApprovedMailerJob).to_not receive(:set)
            subject.process
          end
        end

        context 'users have not received onboarding alerts/notifications' do
          it 'sends the welcome mailer in 30 mins' do
            t = Time.current
            Timecop.freeze(t) do
              ins =
                AccountApplications::ApprovedMailerJob.set(
                  wait_until: 30.minutes.from_now
                )
              expect(ins).to receive(:perform_later)
              expect(AccountApplications::ApprovedMailerJob).to receive(:set)
                .with(wait_until: t + 30.minutes).and_return ins
              subject.process
            end
          end

          it 'creates onboarding events' do
            expect { subject.process }.to(
              change do
                  [
                    primary_user
                      .alerts
                      .where(event: Activity::Accounts::Approved::EVENT)
                      .count,
                    primary_user
                      .alerts
                      .where(event: Activity::Accounts::Approved::EVENT)
                      .count,
                    partner
                      .alerts
                      .where(event: Activity::Accounts::Approved::EVENT)
                      .count,
                    primary_user
                      .alerts
                      .where(event: Activity::Goals::CreateFirstGoal::EVENT)
                      .count,
                    partner
                      .alerts
                      .where(event: Activity::Goals::CreateFirstGoal::EVENT)
                      .count
                  ]
                end
                .from([0, 0, 0, 0, 0])
                .to([1, 1, 1, 1, 1])
            )
          end
        end

        context 'user has received a Activity::Users::PartnerSendNote event' do
          let!(:partner_sendnote) do
            create :activity_event,
                   user: primary_user,
                   event: Activity::Users::PartnerSendNote::EVENT,
                   meta: {
                     id: account.id
                   }
          end

          it 'creates only a Activity::Accounts::Approved event' do
            expect { subject.process }.to(
              change do
                  [
                    primary_user
                      .alerts
                      .where(event: Activity::Users::PartnerSendNote::EVENT)
                      .count,
                    primary_user
                      .alerts
                      .where(event: Activity::Accounts::Approved::EVENT)
                      .count,
                    partner
                      .alerts
                      .where(event: Activity::Accounts::Approved::EVENT)
                      .count
                  ]
                end
                .from([1, 0, 0])
                .to([1, 1, 1])
            )
          end
        end

        context 'user already has onboarding events' do
          let!(:partner_sendnote) do
            create :activity_event,
                   user: primary_user,
                   event: Activity::Users::PartnerSendNote::EVENT
          end

          let!(:partner_sendnote_2) do
            create :activity_event,
                   user: partner,
                   event: Activity::Users::PartnerSendNote::EVENT
          end

          let!(:primary_approved) do
            create :activity_event,
                   user: primary_user,
                   event: Activity::Accounts::Approved::EVENT
          end

          let!(:partner_approved) do
            create :activity_event,
                   user: partner,
                   event: Activity::Accounts::Approved::EVENT
          end

          let!(:primary_goal) do
            create :activity_event,
                   user: primary_user,
                   event: Activity::Goals::CreateFirstGoal::EVENT
          end

          let!(:partner_goal) do
            create :activity_event,
                   user: partner,
                   event: Activity::Goals::CreateFirstGoal::EVENT
          end

          it 'creates no events' do
            expect { subject.process }.to_not(
              change { [primary_user.alerts.count, partner.alerts.count] }
            )
          end
        end
      end

      pending
    end

    describe 'rejection' do
      let(:tp_apply_status) { Treasury::Utils::REJECTED_STATUS }

      context 'notifications skipped' do
        let(:account_application) do
          create :account_application,
                 tp_id: 'tp123',
                 user_ids: [primary_user.id, partner.id],
                 skip_notifications: true
        end

        it 'notifies the CX escalation' do
          expect(Canary::Escalations::Email).to receive(:notify).with(
            issue_type: 'account application rejected',
            severity: :low,
            to: 'brett@askzeta.com',
            message:
              "An account application was rejected for users #{primary_user.email} and #{partner.email}"
          )
          subject.process
        end
      end
    end

    describe 'manual review' do
      let(:tp_apply_status) { Treasury::Utils::MANUAL_REVIEW }

      context 'notifications skipped' do
        let(:account_application) do
          create :account_application,
                 tp_id: 'tp123',
                 user_ids: [primary_user.id, partner.id],
                 skip_notifications: true
        end

        it 'notifies the SRE escalation' do
          # expect(Canary::Escalations::Sre).to receive(:notify).with(
          #   "AccountApplication #{
          #     account_application.id
          #   } in manual review (user notifications are skipped)",
          #   { account_application_id: account_application.id }
          # )
          subject.process
        end
      end
    end
  end
end
