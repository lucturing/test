require 'rails_helper'

RSpec.describe Payments::CompletionEstimator do
  subject do
    described_class.new(
      send_on: send_on,
      payment_method: payment_method,
      service: service,
      process_now: process_now
    )
  end

  let(:service) { 'standard' }
  let(:process_now) { false }

  describe '#to_hash' do
    before { Timecop.freeze(datetime) }
    after { Timecop.return }

    context 'a bill payment' do
      let(:payment_method) { described_class::CHECK }

      context 'when cutoff is past' do
        let(:datetime) { DateTime.parse('2020-06-01 20:46:00 -0000') }
        let(:send_on) { Date.parse('2020-06-01') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-02'),
            from: Date.parse('2020-06-09'),
            to: Date.parse('2020-06-16')
          )
        end
      end

      context 'a regular business week' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { datetime }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-01'),
            from: Date.parse('2020-06-08'),
            to: Date.parse('2020-06-15')
          )
        end
      end

      context 'a weekend intervenes' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2020-06-04') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-04'),
            from: Date.parse('2020-06-11'),
            to: Date.parse('2020-06-18')
          )
        end
      end

      context 'a bank holiday happens' do
        let(:datetime) { DateTime.parse('2020-07-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2020-07-04') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-07-06'),
            from: Date.parse('2020-07-13'),
            to: Date.parse('2020-07-20')
          )
        end
      end
    end

    context 'a standard ACH' do
      let(:payment_method) { described_class::ACH }
      let(:service) { 'standard' }

      context 'when cutoff is past' do
        let(:datetime) { DateTime.parse('2020-06-01 20:46:00 -0000') }
        let(:send_on) { Date.parse('2020-06-01') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-02'),
            from: Date.parse('2020-06-04'),
            to: Date.parse('2020-06-05')
          )
        end
      end

      context 'a regular business week' do
        let(:datetime) { DateTime.parse('2020-06-01 19:00:00 -0000') }
        let(:send_on) { datetime }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-01'),
            from: Date.parse('2020-06-03'),
            to: Date.parse('2020-06-04')
          )
        end
      end

      context 'a weekend intervenes' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2020-06-04') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-04'),
            from: Date.parse('2020-06-08'),
            to: Date.parse('2020-06-09')
          )
        end
      end

      context 'a bank holiday happens' do
        let(:datetime) { DateTime.parse('2019-07-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2019-07-04') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2019-07-05'),
            from: Date.parse('2019-07-09'),
            to: Date.parse('2019-07-10')
          )
        end
      end
    end

    context 'a sameday ACH' do
      let(:payment_method) { described_class::ACH }
      let(:service) { 'sameday' }

      context 'when cutoff is past' do
        let(:datetime) { DateTime.parse('2020-06-01 20:46:00 -0000') }
        let(:send_on) { Date.parse('2020-06-01') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-02'),
            from: Date.parse('2020-06-02'),
            to: Date.parse('2020-06-04')
          )
        end
      end

      context 'a regular business week' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { datetime }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-01'),
            from: Date.parse('2020-06-01'),
            to: Date.parse('2020-06-03')
          )
        end
      end

      context 'a weekend intervenes' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2020-06-04') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-04'),
            from: Date.parse('2020-06-04'),
            to: Date.parse('2020-06-08')
          )
        end
      end

      context 'a bank holiday happens' do
        let(:datetime) { DateTime.parse('2019-07-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2019-07-04') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2019-07-05'),
            from: Date.parse('2019-07-05'),
            to: Date.parse('2019-07-09')
          )
        end
      end
    end

    context 'a wire' do
      let(:payment_method) { described_class::WIRE }

      context 'when cutoff is past' do
        let(:datetime) { DateTime.parse('2020-06-01 20:46:00 -0000') }
        let(:send_on) { Date.parse('2020-06-01') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-02'),
            from: Date.parse('2020-06-02'),
            to: Date.parse('2020-06-03')
          )
        end
      end

      context 'a regular business week' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { datetime }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-01'),
            from: Date.parse('2020-06-01'),
            to: Date.parse('2020-06-02')
          )
        end
      end

      context 'a weekend intervenes' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2020-06-05') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-05'),
            from: Date.parse('2020-06-05'),
            to: Date.parse('2020-06-08')
          )
        end
      end

      context 'a bank holiday happens' do
        let(:datetime) { DateTime.parse('2019-07-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2019-07-04') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2019-07-05'),
            from: Date.parse('2019-07-05'),
            to: Date.parse('2019-07-08')
          )
        end
      end
    end

    context 'a check issue' do
      let(:payment_method) { described_class::CHECK_ISSUE }
      let(:service) { 'sameday' }

      context 'when cutoff is past' do
        let(:datetime) { DateTime.parse('2020-06-01 20:46:00 -0000') }
        let(:send_on) { Date.parse('2020-06-01') }

        context 'process_now is false' do
          it 'returns the expected dates' do
            expect(subject.to_hash).to eq(
              adjusted_send_on: Date.parse('2020-06-02'),
              from: Date.parse('2020-06-09'),
              to: Date.parse('2020-06-16')
            )
          end
        end

        context 'process_now is true' do
          let(:process_now) { true }

          it 'returns the expected dates' do
            expect(subject.to_hash).to eq(
              adjusted_send_on: Date.parse('2020-06-01'),
              from: Date.parse('2020-06-09'),
              to: Date.parse('2020-06-16')
            )
          end
        end
      end

      context 'a regular business week' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { datetime }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-01'),
            from: Date.parse('2020-06-08'),
            to: Date.parse('2020-06-15')
          )
        end
      end

      context 'a weekend intervenes' do
        let(:datetime) { DateTime.parse('2020-06-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2020-06-04') }

        it 'returns the expected dates' do
          expect(subject.to_hash).to eq(
            adjusted_send_on: Date.parse('2020-06-04'),
            from: Date.parse('2020-06-11'),
            to: Date.parse('2020-06-18')
          )
        end
      end

      context 'a bank holiday happens' do
        let(:datetime) { DateTime.parse('2019-07-01 09:00:00 -0400') }
        let(:send_on) { Date.parse('2019-07-04') }

        context 'process_now is false' do
          it 'returns the expected dates' do
            expect(subject.to_hash).to eq(
              adjusted_send_on: Date.parse('2019-07-05'),
              from: Date.parse('2019-07-12'),
              to: Date.parse('2019-07-19')
            )
          end
        end

        context 'process_now is true' do
          let(:process_now) { true }

          it 'returns the expected dates' do
            expect(subject.to_hash).to eq(
              adjusted_send_on: Date.parse('2019-07-04'),
              from: Date.parse('2019-07-12'),
              to: Date.parse('2019-07-19')
            )
          end
        end
      end
    end
  end
end
