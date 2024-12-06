require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateDeferredTransfer do
  let(:account) { create(:account, :with_limits) }
  let!(:user) { account.users.first }
  let!(:cp) { create(:counterparty, creator: user, risk_score: 'low') }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:base_args) do
    {
      amount_in_cents: 100_00,
      from_id: account.id,
      from_type: account.class.to_s,
      trigger_object_type: user.class.to_s,
      trigger_object_id: user.id,
      idempotency_key: SecureRandom.hex,
      trigger: 'personal_account_open'
    }
  end

  describe '#resolve' do
    context 'user is not signed in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(**base_args)).to eq OpenStruct.new(
          deferred_transfer: nil,
          errors: [
            { path: %w[attributes user], message: 'must be signed in' }
          ]
        )
      end
    end

    context 'with a logged in user' do
      context 'for a valid book transfer' do
        it 'creates the object and returns succssfully' do
          expect do
            r = subject.resolve(**base_args)
            expect(r.errors).to eq []
            expect(r.deferred_transfer.amount_in_cents).to eq 100_00
            expect(r.deferred_transfer.from).to eq account
            expect(r.deferred_transfer.trigger_object).to eq user
            expect(r.deferred_transfer.trigger).to eq 'personal_account_open'
          end.to change(DeferredTransfer, :count).by(1)
        end
      end

      context 'for a valid ach transfer' do
        let(:args) do
          base_args.merge(from_type: 'Counterparty', from_id: cp.id)
        end
        it 'creates the object and returns succssfully' do
          expect do
            r = subject.resolve(**args)
            expect(r.errors).to eq []
            expect(r.deferred_transfer.amount_in_cents).to eq 100_00
            expect(r.deferred_transfer.from).to eq cp
            expect(r.deferred_transfer.trigger_object).to eq user
            expect(r.deferred_transfer.trigger).to eq 'personal_account_open'
          end.to change(DeferredTransfer, :count).by(1)
        end
      end

      context 'for a valid book from subaccount transfer' do
        let(:goal) do
          create(
            :goal,
            balance_in_cents: 120_00,
            creator: user,
            account:
          )
        end
        let(:args) { base_args.merge(from_type: 'Goal', from_id: goal.id) }

        it 'creates the object and returns successfully' do
          expect do
            r = subject.resolve(**args)
            expect(r.errors).to eq []
            expect(r.deferred_transfer.amount_in_cents).to eq 100_00
            expect(r.deferred_transfer.from).to eq goal
            expect(r.deferred_transfer.trigger_object).to eq user
            expect(r.deferred_transfer.trigger).to eq 'personal_account_open'
          end.to change(DeferredTransfer, :count).by(1)
        end
      end

      context 'when other deferred transfers exist for this trigger' do
        let!(:dt) do
          create(
            :deferred_transfer,
            status: 'pending',
            trigger_object: user,
            trigger: 'personal_account_open'
          )
        end

        it 'expires the other deferred transfers' do
          expect do
            r = subject.resolve(**base_args)
            expect(r).to have_attributes(
              errors: [],
              deferred_transfer: an_instance_of(DeferredTransfer)
            )
            expect(dt.reload.status).to eq 'expired'
          end.to change(DeferredTransfer, :count).by(1)
        end
      end

      context 'for a bad trigger' do
        let(:args) { base_args.merge(trigger: 'bad_trigger') }

        it 'returns an error' do
          expect do
            expect(subject.resolve(**args).errors).to eq(
              [
                {
                  path: %w[attributes trigger],
                  message: 'Is not a currently supported trigger'
                }
              ]
            )
          end.to_not change(DeferredTransfer, :count)
        end
      end

      context 'for a bad trigger object' do
        let(:args) { base_args.merge(trigger_object_type: 'Account') }

        it 'returns an error' do
          expect do
            expect(
              subject
                .resolve(**args)
                .errors
                .include?(
                  {
                    path: %w[attributes triggerObjectType],
                    message: 'Must be a User'
                  }
                )
            ).to eq true
          end.to_not change(DeferredTransfer, :count)
        end
      end

      context 'for a bad from object' do
        let(:args) { base_args.merge(from_type: 'User') }

        it 'returns an error' do
          expect do
            errors = subject.resolve(**args).errors
            expect(
              errors.include?(
                {
                  path: %w[attributes fromId],
                  message:
                    'Must be an Account, Subaccount, Goal, BillReserve or Counterparty this user has access to.'
                }
              )
            ).to eq true
          end.to_not change(DeferredTransfer, :count)
        end
      end

      context 'for a limit violation of a high risk counterparty' do
        let(:args) do
          base_args.merge(
            from_type: 'Counterparty',
            from_id: cp.id,
            amount_in_cents: 300_00
          )
        end

        it 'returns an error' do
          cp.update(risk_score: 'high')
          expect do
            expect(subject.resolve(**args).errors).to eq(
              [
                {
                  path: %w[attributes amountInCents],
                  message:
                    'This transfer will exceed your limit. Please contact your Concierge for more information.'
                }
              ]
            )
          end.to_not change(DeferredTransfer, :count)
        end
      end

      context 'for a limit violation of a low risk counterparty' do
        let(:args) do
          base_args.merge(
            from_type: 'Counterparty',
            from_id: cp.id,
            amount_in_cents: 12_000_00
          )
        end

        it 'returns an error' do
          cp.update(risk_score: 'low')
          expect do
            expect(subject.resolve(**args).errors).to eq(
              [
                {
                  path: %w[attributes amountInCents],
                  message:
                    "Sorry, this is over your incoming transfer limit for #{Date.today.strftime('%m/%d/%Y')}."
                }
              ]
            )
          end.to_not change(DeferredTransfer, :count)
        end
      end

      context 'for a non unique ikey' do
        it 'returns an error' do
          IdempotencyKey.create(key: base_args[:idempotency_key])
          expect do
            errors = subject.resolve(**base_args).errors
            expect(
              errors.include?(
                {
                  path: %w[attributes idempotencyKey],
                  message:
                    'Sorry, it looks like this was a duplicate attempt. Please restart your app and try again'
                }
              )
            ).to eq true
          end.to_not change(DeferredTransfer, :count)
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createDeferredTransfer($input: CreateDeferredTransferInput!) {
        createDeferredTransfer(input: $input) {
          deferredTransfer {
            id
            amountInCents
          }
          errors {
            path
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(mutation_string, variables: { input: base_args }, context: ctx)
    end

    context 'for a valid object' do
      it 'returns successfully' do
        expect(response.data['createDeferredTransfer']['errors']).to eq []
        expect(
          response.data['createDeferredTransfer']['deferredTransfer']['id']
        ).to_not eq nil
      end
    end
  end
end
