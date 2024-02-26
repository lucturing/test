require 'rails_helper'

RSpec.describe Transactions::StatusTimeline::Deriver do
  let_it_be(:account) { create :account }
  let_it_be(:user) { account.users.first }
  let_it_be(:card) { create(:card, user: user, account: account) }
  let_it_be(:ach_counterparty) { create(:counterparty, :ach, creator: user) }
  let_it_be(:wire_counterparty) { create(:counterparty, :wire, creator: user) }
  let_it_be(:check_counterparty) do
    create(:counterparty, :check, creator: user)
  end

  describe '#timeline' do
    subject { described_class.new(tran: tran) }

    context 'with a pending card transaction' do
      let(:tran) { create :tran, :pending_card, owner: user, card: card }

      it 'contains the correct status line item' do
        expect(subject.timeline).to contain_exactly(
          {
            description: "#{tran.card.user.first_name.possessive} card swiped",
            timestamp: tran.tran_events.hold.first.extended_timestamp,
            position: 1,
            active: true
          },
          {
            description: 'Transaction pending',
            timestamp: nil,
            position: 2,
            active: false
          }
        )
      end
    end

    context 'with a posted card transaction (and no owner recorded yet)' do
      let(:tran) { create :posted_tran, external_trace_id: '12234', card: nil }
      let!(:tran_event) do
        create :tran_event,
               :withdrawal,
               tran: tran,
               extended_timestamp: Time.current.beginning_of_minute
      end

      it 'contains the correct status line items' do
        expect(subject.timeline).to contain_exactly(
          {
            description: 'Card swiped',
            timestamp: tran_event.extended_timestamp,
            position: 1,
            active: false
          },
          {
            description: 'Transaction posted',
            timestamp: tran.occurred_at,
            position: 2,
            active: true
          }
        )
      end
    end

    context 'with a virtual card transaction' do
      let(:tran) do
        create :tran,
               :posted_card,
               owner: user,
               card: card.tap { |c| c.update(modality: :virtual) },
               amount_in_cents: 300_25
      end

      it 'contains the correct status line items' do
        expect(subject.timeline).to contain_exactly(
          {
            description:
              "#{tran.card.user.first_name.possessive} virtual card swiped",
            timestamp: tran.tran_events.hold.first.extended_timestamp,
            position: 1,
            active: false
          },
          {
            description: 'Transaction posted',
            timestamp: tran.occurred_at,
            position: 2,
            active: true
          }
        )
      end
    end

    context 'with a transfer transaction' do
      context 'with an incoming transfer' do
        let(:tran) do
          create :tran,
                 transfer:
                   create(
                     :transfer,
                     to: ach_counterparty,
                     from: account,
                     account: account,
                     processed_at: Time.current.beginning_of_minute
                   )
        end

        it 'contains the correct status line items' do
          expect(subject.timeline).to contain_exactly(
            {
              description:
                "#{tran.transfer.creator.first_name} initiated a transfer",
              timestamp: tran.transfer.processed_at,
              position: 1,
              active: false
            },
            {
              description: 'Transaction posted',
              timestamp: tran.occurred_at,
              position: 2,
              active: true
            }
          )
        end
      end

      context 'with an outgoing ACH transfer' do
        let(:tran) do
          create :tran,
                 transfer:
                   create(
                     :transfer,
                     to: ach_counterparty,
                     from: account,
                     account: account,
                     processed_at: Time.current.beginning_of_minute
                   )
        end

        it 'contains the correct status line items' do
          expect(subject.timeline).to contain_exactly(
            {
              description:
                "#{tran.transfer.creator.first_name} initiated a transfer",
              timestamp: tran.transfer.processed_at,
              position: 1,
              active: false
            },
            {
              description: 'Transaction posted',
              timestamp: tran.occurred_at,
              position: 2,
              active: true
            }
          )
        end
      end

      context 'with a transaction from a payday instance transfer' do
        let(:tran) do
          create :tran,
                 transfer:
                   create(
                     :transfer,
                     :zeta_pay,
                     from: create(:account),
                     to: account.tap { |a| a.update(zeta_pay_eligible: true) }
                   )
        end

        it 'contains the correct status line items' do
          expect(subject.timeline).to contain_exactly(
            {
              description: 'Zeta initiated a transfer',
              timestamp: tran.transfer.processed_at,
              position: 1,
              active: false
            },
            {
              description: 'Transaction posted',
              timestamp: tran.occurred_at,
              position: 2,
              active: true
            }
          )
        end
      end

      context 'with an outgoing paysomeone ACH transfer' do
        let(:tran) do
          create :tran,
                 transfer:
                   create(
                     :transfer,
                     :paysomeone,
                     to: ach_counterparty,
                     from: account,
                     account: account,
                     processed_at: Time.current.beginning_of_minute
                   )
        end
        it 'contains the correct status line items' do
          expect(subject.timeline).to contain_exactly(
            {
              description:
                "#{tran.transfer.creator.first_name} sent an ACH payment",
              timestamp: tran.transfer.processed_at,
              position: 1,
              active: false
            },
            {
              description: 'Transaction posted',
              timestamp: tran.occurred_at,
              position: 2,
              active: true
            }
          )
        end
      end

      context 'with a paysomeone check transfer' do
        let(:tran) do
          create :tran,
                 transfer:
                   create(
                     :transfer,
                     :paysomeone,
                     to: check_counterparty,
                     from: account,
                     account: account,
                     processed_at: Time.current.beginning_of_minute
                   )
        end
        it 'contains the correct status line items' do
          expect(subject.timeline).to contain_exactly(
            {
              description: "#{tran.transfer.creator.first_name} mailed a check",
              timestamp: tran.transfer.processed_at,
              position: 1,
              active: false
            },
            {
              description: 'Transaction posted',
              timestamp: tran.occurred_at,
              position: 2,
              active: true
            }
          )
        end
      end

      context 'with a paysomeone check transfer fee' do
        let(:tran) do
          create :tran,
                 amount_in_cents: -20_00,
                 owner: user,
                 transfer:
                   create(
                     :transfer,
                     :ach_debit,
                     account: account,
                     source:
                       create(
                         :internal_adjustment,
                         from: create(:internal_account),
                         code: Fee::CHECK_ISSUE_KEY,
                         to: account
                       ),
                     processed_at: Time.current.beginning_of_minute
                   )
        end

        it 'contains the correct status line items' do
          expect(subject.timeline).to eq(
            [
              {
                description: "#{user.first_name} mailed a check",
                timestamp: tran.occurred_at,
                position: 1,
                active: false
              },
              {
                description: 'Transaction posted',
                timestamp: tran.occurred_at,
                position: 2,
                active: true
              }
            ]
          )
        end
      end

      context 'with a paysomeone wire transfer' do
        let(:tran) do
          create :tran,
                 transfer:
                   create(
                     :transfer,
                     :wire,
                     :paysomeone,
                     account: account,
                     processed_at: Time.current.beginning_of_minute
                   )
        end

        it 'contains the correct status line items' do
          expect(subject.timeline).to contain_exactly(
            {
              description:
                "#{tran.transfer.creator.first_name} sent a wire payment",
              timestamp: tran.transfer.processed_at,
              position: 1,
              active: false
            },
            {
              description: 'Transaction posted',
              timestamp: tran.occurred_at,
              position: 2,
              active: true
            }
          )
        end
      end

      context 'with a recurring transfer' do
        context 'with an unsettled incoming transfer' do
          let(:tran) do
            create :tran,
                   scheduled_settlement_at: 1.day.from_now.beginning_of_minute,
                   transfer:
                     create(
                       :transfer,
                       :ach_debit,
                       :recurring,
                       account: account,
                       processed_at: Time.current.beginning_of_minute
                     )
          end

          it 'contains the correct status line items' do
            expect(subject.timeline).to eq(
              [
                {
                  description:
                    "Zeta initiated a transfer for #{tran.transfer.creator.first_name}",
                  timestamp: tran.transfer.processed_at,
                  position: 1,
                  active: false
                },
                {
                  description: 'Transaction posted',
                  timestamp: tran.occurred_at,
                  position: 2,
                  active: true
                },
                {
                  description: 'Bank hold will be released',
                  timestamp:
                    tran
                      .hold_release_date
                      .in_time_zone('Eastern Time (US & Canada)')
                      .change(hour: 18, min: 0, sec: 0),
                  position: 3,
                  active: false
                }
              ]
            )
          end
        end

        context 'with a settled incoming transfer' do
          let(:tran) do
            create :tran,
                   scheduled_settlement_at: 1.day.ago,
                   hold_released_at: Time.current.beginning_of_minute,
                   transfer:
                     create(
                       :transfer,
                       :ach_debit,
                       :recurring,
                       account: account,
                       processed_at: Time.current.beginning_of_minute
                     )
          end

          it 'contains the correct status line items' do
            expect(subject.timeline).to eq(
              [
                {
                  description:
                    "Zeta initiated a transfer for #{tran.transfer.creator.first_name}",
                  timestamp: tran.transfer.processed_at,
                  position: 1,
                  active: false
                },
                {
                  description: 'Transaction posted',
                  timestamp: tran.occurred_at,
                  position: 2,
                  active: false
                },
                {
                  description: 'Bank hold released',
                  timestamp: tran.hold_release_date,
                  position: 3,
                  active: true
                }
              ]
            )
          end
        end

        context 'with an outgoing ACH transfer' do
          let(:tran) do
            create :tran,
                   transfer:
                     create(
                       :transfer,
                       :ach_credit,
                       :recurring,
                       account: account,
                       processed_at: Time.current.beginning_of_minute
                     )
          end

          it 'contains the correct status line items' do
            expect(subject.timeline).to contain_exactly(
              {
                description:
                  "Zeta initiated a transfer for #{tran.transfer.creator.first_name}",
                timestamp: tran.transfer.processed_at,
                position: 1,
                active: false
              },
              {
                description: 'Transaction posted',
                timestamp: tran.occurred_at,
                position: 2,
                active: true
              }
            )
          end
        end

        context 'with an outgoing paysomeone ACH transfer' do
          let(:tran) do
            create :tran,
                   transfer:
                     create(
                       :transfer,
                       :ach_credit,
                       :recurring,
                       :paysomeone,
                       account: account,
                       processed_at: Time.current.beginning_of_minute
                     )
          end
          it 'contains the correct status line items' do
            expect(subject.timeline).to contain_exactly(
              {
                description:
                  "Zeta sent an ACH payment for #{tran.transfer.creator.first_name}",
                timestamp: tran.transfer.processed_at,
                position: 1,
                active: false
              },
              {
                description: 'Transaction posted',
                timestamp: tran.occurred_at,
                position: 2,
                active: true
              }
            )
          end
        end

        context 'with a paysomeone check transfer' do
          let(:tran) do
            create :tran,
                   transfer:
                     create(
                       :transfer,
                       :check,
                       :recurring,
                       :paysomeone,
                       account: account,
                       processed_at: Time.current.beginning_of_minute
                     )
          end
          it 'contains the correct status line items' do
            expect(subject.timeline).to contain_exactly(
              {
                description:
                  "Zeta mailed a check for #{tran.transfer.creator.first_name}",
                timestamp: tran.transfer.processed_at,
                position: 1,
                active: false
              },
              {
                description: 'Transaction posted',
                timestamp: tran.occurred_at,
                position: 2,
                active: true
              }
            )
          end
        end

        context 'with a paysomeone wire transfer' do
          let(:tran) do
            create :tran,
                   transfer:
                     create(
                       :transfer,
                       :recurring,
                       :wire,
                       :paysomeone,
                       account: account,
                       processed_at: Time.current.beginning_of_minute
                     )
          end

          it 'contains the correct status line items' do
            expect(subject.timeline).to contain_exactly(
              {
                description:
                  "Zeta sent a wire payment for #{tran.transfer.creator.first_name}",
                timestamp: tran.transfer.processed_at,
                position: 1,
                active: false
              },
              {
                description: 'Transaction posted',
                timestamp: tran.occurred_at,
                position: 2,
                active: true
              }
            )
          end
        end
      end
    end

    context 'with check deposit transaction' do
      let(:tran) do
        create :tran,
               check_deposit:
                 create(
                   :check_deposit,
                   amount_in_cents: 6000_00,
                   creator: account.users.first,
                   account: account,
                   submitted_at: Time.current.beginning_of_minute
                 )
      end
      let(:check_deposit) { tran.check_deposit }

      context 'with all funds released' do
        let!(:te1) do
          create :tran_event,
                 amount_in_cents: 225_00,
                 check_deposit: check_deposit,
                 extended_timestamp: 3.days.ago.beginning_of_minute
        end
        let!(:te2) do
          create :tran_event,
                 amount_in_cents: 410_00,
                 check_deposit: check_deposit,
                 extended_timestamp: 2.days.ago.beginning_of_minute
        end
        let!(:te3) do
          create :tran_event,
                 amount_in_cents: 5365_00,
                 check_deposit: check_deposit,
                 extended_timestamp: 1.day.ago.beginning_of_minute
        end

        it 'contains the correct status line items' do
          expect(subject.timeline).to contain_exactly(
            {
              description:
                "#{tran.check_deposit.creator.first_name} deposited a check",
              timestamp: check_deposit.submitted_at,
              position: 1,
              active: false
            },
            {
              description: '$225.00 released',
              timestamp: te1.extended_timestamp,
              position: 2,
              active: false
            },
            {
              description: '$410.00 released',
              timestamp: te2.extended_timestamp,
              position: 3,
              active: false
            },
            {
              description: '$5,365.00 released',
              timestamp: te3.extended_timestamp,
              position: 4,
              active: true
            }
          )
        end

        context 'returned' do
          let!(:te1) do
            create :tran_event,
                   amount_in_cents: 225_00,
                   check_deposit: check_deposit,
                   extended_timestamp: 3.days.ago.beginning_of_minute
          end
          let!(:te2) do
            create :tran_event,
                   amount_in_cents: 410_00,
                   check_deposit: check_deposit,
                   extended_timestamp: 2.days.ago.beginning_of_minute
          end
          let!(:te3) do
            create :tran_event,
                   amount_in_cents: -635_00,
                   check_deposit: check_deposit,
                   extended_timestamp: 2.days.ago.beginning_of_minute
          end

          it 'contains the correct status line items' do
            expect(subject.timeline).to contain_exactly(
              {
                description:
                  "#{tran.check_deposit.creator.first_name} deposited a check",
                timestamp: check_deposit.submitted_at,
                position: 1,
                active: false
              },
              {
                description: '$225.00 released',
                timestamp: te1.extended_timestamp,
                position: 2,
                active: false
              },
              {
                description: '$410.00 released',
                timestamp: te2.extended_timestamp,
                position: 3,
                active: false
              },
              {
                description: '- $635.00 reversed',
                timestamp: te3.extended_timestamp,
                position: 4,
                active: true
              }
            )
          end
        end
      end

      context 'without all funds released' do
        let!(:te1) do
          create :tran_event,
                 amount_in_cents: 225_00,
                 check_deposit: check_deposit,
                 extended_timestamp: 3.days.ago.beginning_of_minute
        end

        it 'contains the correct status line items' do
          expect(subject.timeline).to contain_exactly(
            {
              description:
                "#{tran.check_deposit.creator.first_name} deposited a check",
              timestamp: check_deposit.submitted_at,
              position: 1,
              active: false
            },
            {
              description: '$225.00 released',
              timestamp: te1.extended_timestamp,
              position: 2,
              active: true
            },
            {
              description: '$5,775.00 still on bank hold',
              timestamp: nil,
              position: 3,
              active: false
            }
          )
        end
      end
    end

    context 'with an interest transaction' do
      let(:tran) { create :tran, interest: true }

      it 'contains the correct status line items' do
        expect(subject.timeline).to contain_exactly(
          {
            description: 'Zeta made you money',
            timestamp: tran.occurred_at,
            position: 1,
            active: false
          },
          {
            description: 'Transaction posted',
            timestamp: tran.occurred_at,
            position: 2,
            active: true
          }
        )
      end
    end

    context 'with a fee transaction' do
      let(:tran) do
        create :tran,
               amount_in_cents: -20_00,
               transfer:
                 create(
                   :transfer,
                   :ach_debit,
                   account: account,
                   source:
                     create(
                       :internal_adjustment,
                       from: create(:internal_account),
                       to: account
                     ),
                   processed_at: Time.current.beginning_of_minute
                 )
      end

      it 'contains the correct status line items' do
        expect(subject.timeline).to contain_exactly(
          {
            description: 'Zeta charged a fee',
            timestamp: tran.occurred_at,
            position: 1,
            active: false
          },
          {
            description: 'Transaction posted',
            timestamp: tran.occurred_at,
            position: 2,
            active: true
          }
        )
      end
    end

    context 'with any other transaction' do
      let(:tran) { create :tran }

      it 'contains the correct status line item' do
        expect(subject.timeline).to contain_exactly(
          {
            description: 'Transaction posted',
            timestamp: tran.occurred_at,
            position: 1,
            active: true
          }
        )
      end
    end
  end
end
