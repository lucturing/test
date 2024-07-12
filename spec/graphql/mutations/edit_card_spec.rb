require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditCard do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:card_status) { 'unactivated' }
  let(:card) do
    create(
      :card,
      account: account,
      user: user,
      status: card_status,
      tp_id: 'abc123',
      bank_client: 'fbo'
    )
  end

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(id: card.id, status: 'active')).to eq OpenStruct
             .new(
             card: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'updates the name' do
        expect(card.name).to eq 'Test Card'
        subject.resolve(id: card.id, name: 'Test')
        expect(card.reload.name).to eq 'Test'
      end

      context 'when the card is admin frozen' do
        it 'does not update the card' do
          card.update(admin_frozen: true)
          expect { subject.resolve(id: card.id, name: 'Test') }.to_not(
            change { card.reload.name }
          )
        end

        it 'returns an error' do
          card.update(admin_frozen: true)
          expect(subject.resolve(id: card.id, name: 'Test')).to eq OpenStruct
               .new(
               card: card,
               errors: [
                 {
                   path: %w[attributes card],
                   message: 'This card cannot be edited at this time.'
                 }
               ]
             )
        end
      end

      context 'setting a pin' do
        it 'calls to update the pin' do
          updater = Cards::Updater.new(card: card, user: user)
          expect(updater).to receive(:set_pin).with(pin: 1234)
          expect(Cards::Updater).to receive(:new).with(
            card: card,
            user: user
          ).and_return updater

          expect(subject.resolve(id: card.id, pin: 1234)).to eq OpenStruct.new(
               card: card,
               errors: []
             )
        end

        it 'raises an error if the pin is invalid' do
          expect(subject.resolve(id: card.id, pin: 123)).to eq OpenStruct.new(
               card: card,
               errors: [
                 {
                   path: %w[attributes pin],
                   message: 'Your pin must be 4 digits.'
                 }
               ]
             )
        end
      end

      context 'assigning a transaction category' do
        let(:category) do
          create(:category, name: 'test', grouping: 'spend', team: account.team)
        end
        let!(:feature) do
          create(:team_feature, name: TeamFeature::CARDS_PLUS)
          card.account.team.enable_feature(TeamFeature::CARDS_PLUS)
        end

        it 'creates a card category rule' do
          expect {
            subject.resolve(id: card.id, category_id: category.id)
          }.to change(Rule, :count).by(1)
          expect(Rule.last.effect).to eq('category_id' => category.id)
        end
      end

      context 'when editing limits' do
        context 'for a user without permission' do
          it 'doesnt change the limit' do
            expect {
              subject.resolve(id: card.id, limit_amount_in_cents: 123_12)
            }.to_not change(card.limit_restrictions.first, :amount_in_cents)
          end
        end

        context 'for a user with permission' do
          let!(:feature) do
            create(:team_feature, name: TeamFeature::CARDS_PLUS)
            card.account.team.enable_feature(TeamFeature::CARDS_PLUS)
          end
          context 'daily limits' do
            it 'updates the limit amount' do
              r = subject.resolve(id: card.id, limit_amount_in_cents: 123_12)
              expect(r.errors).to eq []
              expect(r.card.id).to eq card.id
              expect(
                r.card.limit_restrictions.first.amount_in_cents
              ).to eq 123_12
            end

            it 'returns an error if the limit is above the threshold' do
              card.account.bank.update(standard_day_physical_card_limit: 100_00)
              r = subject.resolve(id: card.id, limit_amount_in_cents: 123_12)
              expect(r.card.id).to eq card.id
              expect(r.errors).to eq(
                [
                  {
                    path: %w[attributes limitAmountInCents],
                    message: '$123.12 is over the max limit of $100.00'
                  }
                ]
              )
            end

            it 'resets the limit when provided' do
              r = subject.resolve(id: card.id, limit_amount_in_cents: 123_12)
              expect(
                r.card.limit_restrictions.first.amount_in_cents
              ).to eq 123_12
              expect(
                r.card.limit_restrictions.first.user_set_limit_at
              ).to_not eq nil

              r = subject.resolve(id: card.id, reset_daily_limit: true)
              expect(r.card.id).to eq card.id
              expect(r.errors).to eq []
              month_limit =
                card.reload.limit_restrictions.find_by(
                  period: LimitRestriction::PERIOD_DAY
                )
              expect(month_limit.amount_in_cents).to eq 2500_00
              expect(month_limit.user_set_limit_at).to eq nil
            end
          end

          context 'monthly limits' do
            context 'and the card has never had a monthly limit' do
              it 'creates a limit restriction' do
                expect(
                  card.limit_restrictions.find_by(
                    period: LimitRestriction::PERIOD_MONTH
                  )
                ).to eq nil
                r =
                  subject.resolve(
                    id: card.id,
                    monthly_limit_amount_in_cents: 123_12
                  )
                expect(r.card.id).to eq card.id
                expect(r.errors).to eq []
                month_limit =
                  card.reload.limit_restrictions.find_by(
                    period: LimitRestriction::PERIOD_MONTH
                  )
                expect(month_limit.amount_in_cents).to eq 123_12
                expect(month_limit.user_set_limit_at).to_not eq nil
              end
            end

            context 'and the card has had a previous monthly limit' do
              before do
                card.limit_restrictions.create(
                  period: LimitRestriction::PERIOD_MONTH,
                  limit_type: card.limit_type,
                  amount_in_cents: 42_322,
                  user_set_limit_at: Time.current
                )
              end

              it 'updates the limit restriction' do
                r =
                  subject.resolve(
                    id: card.id,
                    monthly_limit_amount_in_cents: 123_12
                  )
                expect(r.card.id).to eq card.id
                expect(r.errors).to eq []
                month_limit =
                  card.reload.limit_restrictions.find_by(
                    period: LimitRestriction::PERIOD_MONTH
                  )
                expect(month_limit.amount_in_cents).to eq 123_12
                expect(month_limit.user_set_limit_at).to_not eq nil
              end

              it 'resets the limit when provided' do
                r = subject.resolve(id: card.id, reset_monthly_limit: true)
                expect(r.card.id).to eq card.id
                expect(r.errors).to eq []
                month_limit =
                  card.reload.limit_restrictions.find_by(
                    period: LimitRestriction::PERIOD_MONTH
                  )
                expect(month_limit.amount_in_cents).to eq 2500_00 * 31
                expect(month_limit.user_set_limit_at).to eq nil
              end
            end
          end
        end
      end

      context 'when editing status' do
        it 'changes an unactivated card to active' do
          allow_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
              :update
            )
            .with(id: card.tp_id, params: { status: 'active' })
            .and_return(
              Vault::Responses::Generic.new(
                OpenStruct.new(
                  body: { id: card.tp_id, status: 'active' }.to_json
                )
              )
            )
          expect(
            subject.resolve(id: card.id, status: 'active')
          ).to eq OpenStruct.new(card: card.reload, errors: [])

          expect(card.status).to eq 'active'
        end

        it 'changes an activated card to suspended' do
          card.update(status: 'active')
          allow_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
              :update
            )
            .with(id: card.tp_id, params: { status: 'suspended' })
            .and_return(
              Vault::Responses::Generic.new(
                OpenStruct.new(
                  body: { id: card.tp_id, status: 'suspended' }.to_json
                )
              )
            )
          expect(
            subject.resolve(id: card.id, status: 'suspended')
          ).to eq OpenStruct.new(card: card.reload, errors: [])

          expect(card.status).to eq 'suspended'
        end

        it 'changes an suspended card to active' do
          card.update(status: 'suspended')
          allow_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
              :update
            )
            .with(id: card.tp_id, params: { status: 'active' })
            .and_return(
              Vault::Responses::Generic.new(
                OpenStruct.new(
                  body: { id: card.tp_id, status: 'active' }.to_json
                )
              )
            )
          expect(
            subject.resolve(id: card.id, status: 'active')
          ).to eq OpenStruct.new(card: card.reload, errors: [])

          expect(card.status).to eq 'active'
        end

        it 'changes an active card to terminated' do
          allow_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
              :update
            )
            .with(id: card.tp_id, params: { status: 'terminated' })
            .and_return(
              Vault::Responses::Generic.new(
                OpenStruct.new(
                  body: { id: card.tp_id, status: 'terminated' }.to_json
                )
              )
            )
          allow_any_instance_of(Cards::IssuanceRecorder).to receive(
            :issue_new_card
          ).and_return CardIssueRecord.new
          allow_any_instance_of(User).to receive(:owner_id_for_account).with(
            card.account
          ).and_return 'abc123'
          expect(
            subject.resolve(id: card.id, status: 'terminated', reason: 'stolen')
          ).to eq OpenStruct.new(
               card: card.reload,
               errors: [
                 {
                   path: %w[attributes status],
                   message:
                     "Card was canceled, but its replacement couldn't be issued. Please contact your Concierge."
                 }
               ]
             )

          expect(card.status).to eq 'terminated'
          expect(card.termination_reason).to eq 'stolen'
        end

        it 'returns an error if you try and terminate a card without a reason' do
          expect(
            subject.resolve(id: card.id, status: 'terminated')
          ).to eq OpenStruct.new(
               card: card.reload,
               errors: [
                 {
                   path: %w[attributes status],
                   message: "You can't cancel a card without a valid reason."
                 }
               ]
             )

          expect(card.status).to eq 'unactivated'
          expect(card.termination_reason).to eq nil
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation editCard($input: EditCardInput!) {
        editCard(input: $input) {
          card {
            id
            status
          }

          errors {
            path
            message
          }
        }
      }
      GRAPHQL

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            id: card.id,
            status: 'active'
          }
        },
        context: ctx
      )
    end

    before do
      allow_any_instance_of(Vault::Interfaces::Treasury::Card).to receive(
          :update
        )
        .with(id: card.tp_id, params: { status: 'active' })
        .and_return(
          Vault::Responses::Generic.new(
            OpenStruct.new(body: { id: card.tp_id, status: 'active' }.to_json)
          )
        )
    end

    it 'should return the expected response' do
      c = response.data.dig('editCard', 'card')
      expect(c['id']).to eq card.id.to_s
      expect(c['status']).to eq 'active'
    end
  end
end
