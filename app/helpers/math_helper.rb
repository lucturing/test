module MathHelper
  def avg(arr, round: false)
    base = ('%.2f' % (arr.sum.to_f / arr.size)).to_f
    round ? base.round : base
  end

  def median(arr, round: false)
    return nil if arr.empty?
    sorted = arr.sort
    len = sorted.length
    base = (sorted[(len - 1) / 2] + sorted[len / 2]) / 2.0
    base = ('%.2f' % base).to_f
    round ? base.round : base
  end
end
