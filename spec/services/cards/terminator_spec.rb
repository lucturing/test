require 'rails_helper'

RSpec.describe Cards::Terminator, :include_vault_client do
  let(:account) { create(:account, last_available_balance: 100_00) }
  let!(:phy_card_product) { create(:card_product, modality: 'physical') }
  let!(:user) do
    account
      .users
      .first
      .tap { |u| u.account_ownerships.update_all(tp_owner_id: 'abc123') }
  end
  let!(:card) do
    create(
      :card,
      account:,
      user:,
      tp_id: 'abc123',
      status: 'unactivated',
      card_product: phy_card_product
    )
  end
  let(:termination_reason) { 'other' }
  let(:issue_new_card) { false }
  let(:subject) do
    described_class.new(
      card:,
      reason: termination_reason,
      issue_new_card:
    )
  end

  before { mock_env_key('CHARGE_CARD_FEES' => 'true') }

  describe '#process' do
    describe '#terminate' do
      it 'returns false with an error if the reason is invalid' do
        terminator = described_class.new(card:, reason: 'because')
        expect(terminator.process).to eq false
        expect(terminator.errors).to eq [
          { reason: 'Must be a valid termination reason.' }
        ]
      end

      it 'allows other as a reason' do
        expect(account.vault_client.card_api).to receive(:update)
          .with(id: card.tp_id, params: { status: 'terminated' })
          .and_return(
            Vault::Responses::Generic.new(
              OpenStruct.new(
                body: { id: card.tp_id, status: 'terminated' }.to_json
              )
            )
          )
        expect(subject.process).to_not eq false
        expect(subject.errors).to eq []
      end

      context 'with an internal astra counterparty' do
        let!(:counterparty) do
          create(
            :counterparty,
            context: 'internal',
            astra_id: 'abc123',
            creator: user
          )
        end

        before { card.update(internal_counterparty: counterparty) }
        it 'deregisters the counterparty' do
          expect(Astra::Cards::Destroyer).to receive(:new)
            .with(counterparty:)
            .and_call_original
          expect_any_instance_of(Astra::Cards::Destroyer).to receive(:process)
          subject.process
        end
      end

      context 'with a TP error on cancellation' do
        let(:error_response) do
          Vault::Responses::Generic.new(
            OpenStruct.new(
              status: 400,
              body: {
                error: {
                  code: 'invalid_request',
                  message: 'You smell'
                }
              }.to_json
            )
          )
        end
        before do
          allow(vault_client.card_api).to receive(:update) { error_response }
        end

        it 'returns false with an error' do
          expect(subject.process).to eq false
          expect(subject.errors).to eq [
            { status: 'Card could not be canceled. Please try again later.' }
          ]
          expect(ErrorLog.last).to have_attributes(
            message: 'Standard Card could not be terminated.',
            source: card,
            data: {
              'response' => error_response.as_json
            }
          )
        end
      end

      context 'for a damaged card' do
        let(:termination_reason) { Card::DAMAGED }

        it 'does not terminate the card' do
          expect { subject.process }.to_not(
            change { card.reload.status }.from(Card::UNACTIVATED)
          )
        end

        it 'records the termination reason' do
          expect { subject.process }.to(
            change { card.reload.termination_reason }
              .from(nil)
              .to(termination_reason)
          )
        end

        it 'sets a replacement_requested_at timestamp on the card' do
          expect { subject.process }.to(
            change { card.reload.replacement_requested_at }
              .from(nil)
              .to(a_kind_of(Time))
          )
        end

        it 'issues a new card to the user for this account' do
          expect { subject.process }.to(
            change { user.cards.reload.where(account:).count }.by(1)
          )
        end
      end

      context 'for a lost card' do
        let(:termination_reason) { Card::LOST }

        it 'terminates the card and records an activity event' do
          expect(account.vault_client.card_api).to receive(:update)
            .with(id: card.tp_id, params: { status: 'terminated' })
            .and_return(
              build(:api_response,
                    body: {
                      id: card.tp_id,
                      status: 'terminated'
                    })
            )
          expect(ActivityEvent).to receive(:create)
            .with(
              user: card.user,
              event: "card_#{termination_reason}",
              meta: {
                id: card.id
              }
            )
            .and_call_original
          expect { subject.process }.to change(ActivityEvent, :count).by(1)
          expect(subject.errors).to eq []
          expect(card.reload.status).to eq 'terminated'
        end

        context 'when issuing a new card' do
          let(:issue_new_card) { true }
          it 'terminates the existing card and issues a new one when specified' do
            expect(account.vault_client.card_api).to receive(:update)
              .with(id: card.tp_id, params: { status: 'terminated' })
              .and_return(
                Vault::Responses::Generic.new(
                  OpenStruct.new(
                    body: { id: card.tp_id, status: 'terminated' }.to_json
                  )
                )
              )
            expect(user).to receive(:owner_id_for_account).with(
              account
            ).and_return 'abc1234'
            issuer =
              Cards::IssuanceRecorder.new(
                user:,
                account:,
                card_product: card.card_product
              )
            expect(issuer).to receive(:issue_new_card).and_call_original
            expect(Cards::IssuanceRecorder).to receive(:new).with(
              user:,
              account:,
              companion: nil,
              card_product: card.card_product,
              override_active_check: false,
              fee_code: Cards::FeeCodeDeriver::ACTIVE_REPLACEMENT_CODE,
              fee_override_reason: nil,
              replaces_card_id: card.id,
              skip_auto_enqueue: true
            ).and_return issuer
            expect { subject.process }.to change(CardIssueRecord, :count).by(1)
            expect(subject.errors).to eq []
            expect(card.reload.status).to eq 'terminated'
          end

          it 'terminates the existing card and safely handles an error when attempting to issue a new one' do
            expect(account.vault_client.card_api).to receive(:update)
              .with(id: card.tp_id, params: { status: 'terminated' })
              .and_return(
                Vault::Responses::Generic.new(
                  OpenStruct.new(
                    body: { id: card.tp_id, status: 'terminated' }.to_json
                  )
                )
              )
            issuer =
              Cards::IssuanceRecorder.new(
                user:,
                account:,
                card_product: card.card_product
              )
            expect(issuer).to receive(
              :issue_new_card
            ).and_return CardIssueRecord.new
            expect(Cards::IssuanceRecorder).to receive(:new).with(
              user:,
              account:,
              companion: nil,
              card_product: card.card_product,
              override_active_check: false,
              fee_code: 'active_replacement_fee',
              fee_override_reason: nil,
              replaces_card_id: card.id,
              skip_auto_enqueue: true
            ).and_return issuer
            expect { subject.process }.to change(CardIssueRecord, :count).by(0)
            expect(subject.errors).to eq(
              [
                {
                  status:
                    "Card was canceled, but its replacement couldn't be issued. Please contact your Concierge."
                }
              ]
            )
            expect(card.reload.status).to eq 'terminated'
          end
        end
      end

      context 'for a stolen card' do
        let(:termination_reason) { Card::STOLEN }

        it 'terminates the card and records an activity event' do
          expect(account.vault_client.card_api).to receive(:update)
            .with(id: card.tp_id, params: { status: 'terminated' })
            .and_return(
              build(:api_response,
                    body: {
                      id: card.tp_id,
                      status: 'terminated'
                    })
            )
          expect(ActivityEvent).to receive(:create)
            .with(
              user: card.user,
              event: "card_#{termination_reason}",
              meta: {
                id: card.id
              }
            )
            .and_call_original
          expect { subject.process }.to change(ActivityEvent, :count).by(1)
          expect(subject.errors).to eq []
          expect(card.reload.status).to eq 'terminated'
        end

        context 'when issuing a new card' do
          let(:issue_new_card) { true }
          it 'terminates the existing card and issues a new one when specified' do
            expect(account.vault_client.card_api).to receive(:update)
              .with(id: card.tp_id, params: { status: 'terminated' })
              .and_return(
                Vault::Responses::Generic.new(
                  OpenStruct.new(
                    body: { id: card.tp_id, status: 'terminated' }.to_json
                  )
                )
              )
            expect(user).to receive(:owner_id_for_account).with(
              account
            ).and_return 'abc1234'
            issuer =
              Cards::IssuanceRecorder.new(
                user:,
                account:,
                card_product: card.card_product
              )
            expect(issuer).to receive(:issue_new_card).and_call_original
            expect(Cards::IssuanceRecorder).to receive(:new).with(
              user:,
              account:,
              companion: nil,
              card_product: card.card_product,
              override_active_check: false,
              fee_code: 'free',
              fee_override_reason: nil,
              replaces_card_id: card.id,
              skip_auto_enqueue: true
            ).and_return issuer
            expect { subject.process }.to change(CardIssueRecord, :count).by(1)
            expect(subject.errors).to eq []
            expect(card.reload.status).to eq 'terminated'
          end

          it 'terminates the existing card and safely handles an error when attempting to issue a new one' do
            expect(account.vault_client.card_api).to receive(:update)
              .with(id: card.tp_id, params: { status: 'terminated' })
              .and_return(
                Vault::Responses::Generic.new(
                  OpenStruct.new(
                    body: { id: card.tp_id, status: 'terminated' }.to_json
                  )
                )
              )
            issuer =
              Cards::IssuanceRecorder.new(
                user:,
                account:,
                card_product: card.card_product
              )
            expect(issuer).to receive(
              :issue_new_card
            ).and_return CardIssueRecord.new
            expect(Cards::IssuanceRecorder).to receive(:new).with(
              user:,
              account:,
              companion: nil,
              card_product: card.card_product,
              override_active_check: false,
              fee_code: 'free',
              fee_override_reason: nil,
              replaces_card_id: card.id,
              skip_auto_enqueue: true
            ).and_return issuer
            expect { subject.process }.to change(CardIssueRecord, :count).by(0)
            expect(subject.errors).to eq(
              [
                {
                  status:
                    "Card was canceled, but its replacement couldn't be issued. Please contact your Concierge."
                }
              ]
            )
            expect(card.reload.status).to eq 'terminated'
          end
        end
      end
    end
  end
end
