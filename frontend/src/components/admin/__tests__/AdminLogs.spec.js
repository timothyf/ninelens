import { flushPromises, mount } from '@vue/test-utils'
import { afterEach, describe, expect, it, vi } from 'vitest'
import AdminLogs from '../AdminLogs.vue'

describe('AdminLogs', () => {
  let wrapper
  afterEach(() => {
    wrapper?.unmount()
    vi.unstubAllGlobals()
    vi.useRealTimers()
  })

  function mockLogs() {
    vi.stubGlobal('fetch', vi.fn().mockResolvedValue({
      ok: true,
      json: async () => ({ data: { lines: ['Started request', '<script>alert(1)</script> ERROR'], environment: 'production', available: true, fetched_at: '2026-12-14T12:00:00Z' } }),
    }))
  }

  it('loads logs as escaped text, searches locally, and changes the tail size', async () => {
    mockLogs()
    wrapper = mount(AdminLogs)
    await flushPromises()
    expect(wrapper.get('pre').text()).toContain('<script>alert(1)</script>')
    expect(wrapper.find('script').exists()).toBe(false)
    await wrapper.get('input[type="search"]').setValue('error')
    expect(wrapper.get('pre').text()).not.toContain('Started request')
    await wrapper.get('select').setValue('2000')
    await flushPromises()
    expect(fetch.mock.calls.at(-1)[0]).toContain('lines=2000')
  })

  it('only polls when enabled and stops after leaving the tab', async () => {
    vi.useFakeTimers()
    mockLogs()
    wrapper = mount(AdminLogs)
    await flushPromises()
    await vi.advanceTimersByTimeAsync(10000)
    expect(fetch).toHaveBeenCalledTimes(1)
    await wrapper.get('input[type="checkbox"]').setValue(true)
    await vi.advanceTimersByTimeAsync(10000)
    expect(fetch).toHaveBeenCalledTimes(2)
    wrapper.unmount()
    await vi.advanceTimersByTimeAsync(10000)
    expect(fetch).toHaveBeenCalledTimes(2)
  })

  it('displays API errors and allows retry', async () => {
    vi.stubGlobal('fetch', vi.fn().mockResolvedValue({ ok: false, json: async () => ({ message: 'Access denied' }) }))
    wrapper = mount(AdminLogs)
    await flushPromises()
    expect(wrapper.get('[role="alert"]').text()).toContain('Access denied')
    mockLogs()
    await wrapper.get('button').trigger('click')
    await flushPromises()
    expect(wrapper.find('[role="alert"]').exists()).toBe(false)
    expect(wrapper.find('pre').exists()).toBe(true)
  })
})
