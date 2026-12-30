const choices = document.querySelectorAll('.switch button')
choices.forEach((button, index) => button.addEventListener('click', () => {
  choices.forEach(item => item.setAttribute('aria-pressed', String(item === button)))
  document.querySelector('#menu').hidden = index === 0
  document.querySelector('.window').hidden = index !== 0
}))
const copy = document.querySelector('#copy')
let reset
copy.addEventListener('click', async () => {
  const code = copy.previousElementSibling
  try {
    await navigator.clipboard.writeText(code.textContent)
    copy.textContent = 'Copied!'
  } catch {
    const range = document.createRange()
    range.selectNodeContents(code)
    window.getSelection().removeAllRanges()
    window.getSelection().addRange(range)
    copy.textContent = 'Press ⌘C'
  }
  clearTimeout(reset)
  reset = setTimeout(() => { copy.textContent = 'Copy' }, 2400)
})
