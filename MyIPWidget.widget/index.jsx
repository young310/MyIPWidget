export const command = `
  LOCAL=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo "N/A")
  PUBLIC=$(curl -s --max-time 5 https://api.ipify.org 2>/dev/null || echo "N/A")
  IFACE=$(route get default 2>/dev/null | grep interface | awk '{print $2}' || echo "en0")
  TIME=$(date '+%H:%M:%S')
  echo "{\\"local\\":\\"$LOCAL\\",\\"public\\":\\"$PUBLIC\\",\\"interface\\":\\"$IFACE\\",\\"time\\":\\"$TIME\\"}"
`

export const refreshFrequency = 30000

export const render = ({ output, error }) => {
  let local = '...', pub = '...', iface = 'en0', time = '--:--:--'

  if (!error && output) {
    try {
      const d = JSON.parse(output)
      local = d.local || 'N/A'
      pub   = d.public || 'N/A'
      iface = d.interface || 'en0'
      time  = d.time || '--:--:--'
    } catch (_) {
      local = pub = 'parse error'
    }
  }

  return (
    <div className="wrap">
      <div className="label">Network Info</div>
      <div className="row">
        <span className="key">Local </span>
        <span className="local">{local}</span>
      </div>
      <div className="row">
        <span className="key">Public</span>
        <span className="pub">{pub}</span>
      </div>
      <div className="footer">{iface} · {time}</div>
    </div>
  )
}

export const style = `
  left: auto;
  right: 20px;
  bottom: 20px;
  top: auto;

  .wrap {
    background: rgba(15, 15, 25, 0.88);
    border: 1px solid rgba(255, 255, 255, 0.08);
    border-radius: 12px;
    padding: 14px 18px;
    font-family: "SF Mono", "Menlo", monospace;
    backdrop-filter: blur(12px);
    -webkit-backdrop-filter: blur(12px);
    min-width: 220px;
  }

  .label {
    color: rgba(255,255,255,0.35);
    font-size: 9px;
    text-transform: uppercase;
    letter-spacing: 2.5px;
    margin-bottom: 10px;
  }

  .row {
    display: flex;
    align-items: baseline;
    gap: 8px;
    margin-bottom: 5px;
  }

  .key {
    color: rgba(255,255,255,0.3);
    font-size: 10px;
    min-width: 42px;
  }

  .local {
    color: #4fc3f7;
    font-size: 15px;
    font-weight: 600;
    letter-spacing: 0.5px;
  }

  .pub {
    color: #aed581;
    font-size: 15px;
    font-weight: 600;
    letter-spacing: 0.5px;
  }

  .footer {
    color: rgba(255,255,255,0.2);
    font-size: 9px;
    margin-top: 10px;
    letter-spacing: 0.5px;
  }
`
