require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeleteGoal do
  let!(:user) { create(:user, :with_account) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:goal) { create(:goal, account: user.main_account, creator: user) }
  let(:unrelated_account) { create :account }

  describe 'resolve' do
    it 'expects an id' do
      expect { subject.resolve }.to raise_error ArgumentError
    end

    it 'returns an error if there is no logged in user' do
      expect(
        described_class
          .new(object: nil, context: {}, field: nil)
          .resolve(id: goal.id)
      ).to eq OpenStruct.new(
        ok: false,
        errors: [{ path: %w[attributes user], message: 'must be signed in' }]
      )
    end

    it 'returns an error if the goal isnt for the signed in user' do
      goal.update(account: unrelated_account)
      expect(subject.resolve(id: goal.id)).to eq OpenStruct.new(
        ok: false,
        errors: [{ path: %w[attributes id], message: 'could not be found' }]
      )
    end

    context 'processes the archiver' do
      it 'defaults to archive_type of hard' do
        arch = Goals::Archiver.new(goal:, user:)
        expect(arch).to receive(:process).and_call_original
        expect(Goals::Archiver).to receive(:new).with(
          goal:,
          user:,
          archive_type: 'hard'
        ).and_return arch
        expect(subject.resolve(id: goal.id)).to eq OpenStruct.new(
          ok: true,
          errors: []
        )
      end

      it 'soft archives' do
        arch = Goals::Archiver.new(goal:, user:, archive_type: 'soft')
        expect(arch).to receive(:process).and_call_original
        expect(Goals::Archiver).to receive(:new).with(
          goal:,
          user:,
          archive_type: 'soft'
        ).and_return arch
        expect(
          subject.resolve(id: goal.id, archive_type: 'soft')
        ).to eq OpenStruct.new(ok: true, errors: [])
      end

      context 'goal is targeted by a payday automation' do
        let(:automation) do
          create(
            :automation,
            account: user.accounts.first,
            amount_in_cents: 1000,
            creator: user
          )
        end
        let(:rule) do
          create(
            :automation_rule,
            :skip_payday_generation,
            automation:,
            disbursements: [{ target: goal, amount_in_cents: 1000 }]
          )
        end

        let!(:automation_instance) do
          create(
            :automation_instance,
            process_on: 2.days.from_now,
            disbursements: [{ target: goal, amount_in_cents: 1000 }],
            automation:,
            automation_rule: rule
          )
        end

        let!(:historical_automation_instance) do
          create(
            :automation_instance,
            :historical,
            process_on: 2.days.ago,
            disbursements: [{ target: goal, amount_in_cents: 1000 }],
            automation:,
            automation_rule: rule
          )
        end

        it 'removes the goal from the automation rule' do
          expect { subject.resolve(id: goal.id) }.to(
            change do
              rule.reload.automation_disbursements.count
            end
            .from(1)
            .to(0)
          )
        end

        context 'if that was the only disbursement for the rule' do
          it 'deactivates the automation' do
            expect { subject.resolve(id: goal.id) }.to(
              change do
                automation.reload.active?
              end
              .from(true)
              .to(false)
            )
          end
        end

        context 'if that was not the only disbursement for the rule' do
          let(:rule) do
            create(
              :automation_rule,
              :skip_payday_generation,
              automation:,
              disbursements: [
                { target: goal, amount_in_cents: 1000 },
                {
                  target:
                    create(:goal, account: user.accounts.first, creator: user),
                  amount_in_cents: 1000
                }
              ]
            )
          end

          it 'does not deactivate the automation' do
            expect { subject.resolve(id: goal.id) }.to_not(
              change { automation.reload.active? }.from(true)
            )
          end
        end

        it 'removes the goal from the payday instance' do
          expect { subject.resolve(id: goal.id) }.to(
            change do
              automation_instance.reload.automation_disbursements.count
            end
            .from(1)
            .to(0)
          )
        end

        it 'does not remove the goal from the historical payday instance' do
          expect { subject.resolve(id: goal.id) }.to_not(
            change do
              historical_automation_instance.reload.automation_disbursements.count
            end
              .from(1)
          )
        end
      end
    end

    it 'returns a generic error if archiving failed' do
      expect_any_instance_of(Goals::Archiver).to receive(
        :process
      ).and_return false
      expect(subject.resolve(id: goal.id)).to eq OpenStruct.new(
        ok: false,
        errors: [
          { path: %w[attributes id], message: 'could not be destroyed' }
        ]
      )
    end
  end
end
