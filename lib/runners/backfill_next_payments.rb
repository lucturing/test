processed = []
errors = []
Bill
  .liabilities
  .not_deleted
  .find_each do |bill|
    next_bp = bill.next_outstanding_bill_payment
    if next_bp
      puts "Bill ##{bill.id} has next outstanding payment #{next_bp.id}, skipping"
    else
      bill.create_upcoming_payments
      processed << bill
    end

    new_next_bp = bill.reload.next_outstanding_bill_payment
    errors << bill if new_next_bp.blank?
  end

puts "#{processed.count} processed"
puts "#{errors.count} unsuccessful"
puts errors.pluck(:id).join(', ')
