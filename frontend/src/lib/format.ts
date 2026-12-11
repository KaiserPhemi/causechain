const ethFormatter = new Intl.NumberFormat('en-US', {
  minimumFractionDigits: 0,
  maximumFractionDigits: 2,
})

export function formatEth(value: number): string {
  return ethFormatter.format(value)
}
